//! Reaching a machine by its address when the ID server does not answer.
//!
//! The server only introduces two machines to each other. What it says about a machine that was
//! reached before is kept here: its signed identity, and the addresses the machine itself named
//! once the viewer was let in. With those the two can do without it, and still encrypt and verify
//! the connection exactly as if it had introduced them.

use crate::server::{create_tcp_connection, ConnectionMeta, ServerPtr};
use hbb_common::{
    allow_err, bail,
    config::{option2bool, Config, LanPeers, PeerConfig},
    log, sleep, tcp, timeout,
    tokio::{self, net::TcpListener},
    ResultType, Stream,
};
use std::{
    collections::HashMap,
    net::{IpAddr, SocketAddr},
    sync::{
        atomic::{AtomicBool, Ordering},
        Mutex,
    },
    time::Duration,
};

/// Not the port of "direct IP access", which takes viewers without encryption.
pub const PORT: u16 = 21120;

/// The setting of the machine that is controlled. On unless it is "N".
pub const OPTION_ALLOW: &str = "nearpc-direct";

// Peer options of the viewer.
const OPTION_IDENTITY: &str = "nearpc-direct-identity";
const OPTION_ADDRESSES: &str = "nearpc-direct-addresses";
/// What the user typed, for a machine behind a router that forwards the port.
const OPTION_ADDRESS: &str = "nearpc-address";

/// How long the server has before the known addresses are tried next to it.
pub const HEAD_START: Duration = Duration::from_secs(3);
const CONNECT_MS: u64 = 5_000;
const MAX_ADDRESSES: usize = 12;

static LISTENING: AtomicBool = AtomicBool::new(false);

lazy_static::lazy_static! {
    // The identities the server vouched for in this process, by ID.
    static ref VERIFIED: Mutex<HashMap<String, Vec<u8>>> = Default::default();
}

fn allowed() -> bool {
    Config::get_option(OPTION_ALLOW) != "N"
        && !option2bool("stop-service", &Config::get_option("stop-service"))
}

/// Takes in viewers who know the address. Runs for as long as the program does.
pub async fn serve(server: ServerPtr) {
    let mut listener: Option<TcpListener> = None;
    loop {
        if !allowed() {
            if listener.take().is_some() {
                log::info!("Exit direct fallback listen");
            }
            LISTENING.store(false, Ordering::Relaxed);
            sleep(1.).await;
            continue;
        }
        let Some(l) = listener.as_ref() else {
            match tcp::listen_any(PORT).await {
                Ok(l) => {
                    log::info!("Direct fallback listening on port {PORT}");
                    LISTENING.store(true, Ordering::Relaxed);
                    listener = Some(l);
                }
                Err(err) => {
                    log::error!("Failed to listen for direct fallback on port {PORT}: {err}");
                    sleep(30.).await;
                }
            }
            continue;
        };
        match timeout(1000, l.accept()).await {
            Ok(Ok((stream, addr))) => {
                stream.set_nodelay(true).ok();
                let local_addr = stream
                    .local_addr()
                    .unwrap_or(Config::get_any_listen_addr(true));
                let server = server.clone();
                tokio::spawn(async move {
                    allow_err!(
                        create_tcp_connection(
                            server,
                            Stream::from(stream, local_addr),
                            addr,
                            true,
                            ConnectionMeta {
                                must_be_secure: true,
                                ..Default::default()
                            },
                        )
                        .await
                    );
                });
            }
            Ok(Err(_)) => sleep(0.1).await,
            Err(_) => {} // time to look at the setting again
        }
    }
}

fn reachable(ip: IpAddr) -> bool {
    match ip {
        IpAddr::V4(ip) => !(ip.is_loopback() || ip.is_link_local() || ip.is_unspecified()),
        // 2000::/3, and fc00::/7 for the networks people make themselves.
        IpAddr::V6(ip) => matches!(ip.segments()[0] >> 13, 1) || ip.segments()[0] >> 9 == 0x7e,
    }
}

/// Where this machine can be reached, for a viewer who has been let in. Empty when it does not
/// listen.
pub fn own_addresses() -> Vec<String> {
    if !LISTENING.load(Ordering::Relaxed) {
        return vec![];
    }
    #[cfg(not(any(target_os = "android", target_os = "ios")))]
    let interfaces = default_net::get_interfaces();
    #[cfg(any(target_os = "android", target_os = "ios"))]
    let interfaces: Vec<default_net::Interface> = vec![];
    let v4 = interfaces
        .iter()
        .flat_map(|i| i.ipv4.iter().map(|n| IpAddr::V4(n.addr)));
    let v6 = interfaces
        .iter()
        .flat_map(|i| i.ipv6.iter().map(|n| IpAddr::V6(n.addr)));
    let mut all: Vec<String> = vec![];
    for ip in v4.chain(v6).filter(|ip| reachable(*ip)) {
        let addr = SocketAddr::new(ip, PORT).to_string();
        if !all.contains(&addr) && all.len() < MAX_ADDRESSES {
            all.push(addr);
        }
    }
    all
}

/// The server vouched for this identity, and it is the one of `id`.
pub fn verified(id: &str, signed_id_pk: &[u8]) {
    VERIFIED
        .lock()
        .unwrap()
        .insert(id.to_owned(), signed_id_pk.to_vec());
}

/// The peer options to keep after the viewer was let in by `id`, which named `addresses`.
pub fn to_remember(id: &str, addresses: Option<&serde_json::Value>) -> Vec<(String, String)> {
    let Some(addresses) = addresses.and_then(|v| v.as_array()) else {
        return vec![];
    };
    let identity = VERIFIED.lock().unwrap().get(id).cloned();
    let addresses: Vec<String> = addresses
        .iter()
        .filter_map(|v| v.as_str()?.parse::<SocketAddr>().ok())
        .filter(|a| reachable(a.ip()))
        .take(MAX_ADDRESSES)
        .map(|a| a.to_string())
        .collect();
    let mut keep = vec![(OPTION_ADDRESSES.to_owned(), addresses.join(","))];
    if let Some(identity) = identity {
        keep.push((OPTION_IDENTITY.to_owned(), crate::encode64(identity)));
    }
    keep
}

/// What the user typed, with the port that belongs to it.
fn with_port(typed: &str) -> Option<String> {
    let typed = typed.trim();
    if typed.is_empty() {
        return None;
    }
    if let Ok(ip) = typed
        .trim_matches(|c| c == '[' || c == ']')
        .parse::<IpAddr>()
    {
        return Some(SocketAddr::new(ip, PORT).to_string());
    }
    if typed.parse::<SocketAddr>().is_ok() {
        return Some(typed.to_owned());
    }
    match typed.rsplit_once(':') {
        Some((_, port)) => port.parse::<u16>().ok().map(|_| typed.to_owned()),
        None => Some(format!("{typed}:{PORT}")),
    }
}

/// A machine that can be reached without the server.
pub struct Known {
    pub identity: Vec<u8>,
    pub addresses: Vec<String>,
}

impl Known {
    pub fn of(id: &str) -> Option<Self> {
        let options = PeerConfig::load(id).options;
        let get = |name: &str| options.get(name).map(String::as_str).unwrap_or_default();
        let nearby = LanPeers::load()
            .peers
            .into_iter()
            .filter(|p| p.id == id)
            .flat_map(|p| p.ip_mac.into_keys())
            .collect::<Vec<_>>();
        Self::new(
            get(OPTION_IDENTITY),
            get(OPTION_ADDRESS),
            get(OPTION_ADDRESSES),
            &nearby,
        )
    }

    fn new(identity: &str, typed: &str, named: &str, nearby: &[String]) -> Option<Self> {
        let identity = crate::decode64(identity).ok().filter(|v| !v.is_empty())?;
        let mut addresses: Vec<String> = vec![];
        let all = std::iter::once(typed)
            .chain(named.split(','))
            .chain(nearby.iter().map(String::as_str));
        for addr in all.filter_map(with_port) {
            if !addresses.contains(&addr) {
                addresses.push(addr);
            }
        }
        (!addresses.is_empty()).then_some(Self {
            identity,
            addresses,
        })
    }
}

/// A plain connection to `address`, still to be verified.
pub async fn dial(address: &str) -> ResultType<Stream> {
    let stream = match address.parse::<SocketAddr>() {
        Ok(addr) => hbb_common::socket_client::connect_tcp_local(addr, None, CONNECT_MS).await?,
        Err(_) => {
            let mut found = timeout(CONNECT_MS, tokio::net::lookup_host(address)).await??;
            let Some(addr) = found.next() else {
                bail!("No address for {address}");
            };
            hbb_common::socket_client::connect_tcp_local(addr, None, CONNECT_MS).await?
        }
    };
    Ok(stream)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn typed_addresses_get_the_port() {
        let port = |s| with_port(s).unwrap_or_default();
        assert_eq!(port(" 192.168.1.5 "), "192.168.1.5:21120");
        assert_eq!(port("26.1.2.3:4000"), "26.1.2.3:4000");
        assert_eq!(port("2001:db8::1"), "[2001:db8::1]:21120");
        assert_eq!(port("[2001:db8::1]:9"), "[2001:db8::1]:9");
        assert_eq!(port("nha.example.com"), "nha.example.com:21120");
        assert_eq!(port("nha.example.com:7"), "nha.example.com:7");
        assert_eq!(port("nha.example.com:x"), "");
        assert_eq!(port(""), "");
    }

    #[test]
    fn a_machine_is_known_by_its_identity_and_an_address() {
        let id = crate::encode64(b"signed");
        let near = ["10.0.0.2".to_owned()];
        assert!(Known::new("", "1.2.3.4", "", &near).is_none());
        assert!(Known::new(&id, "", "", &[]).is_none());
        let known = Known::new(&id, "1.2.3.4", "10.0.0.2:21120,26.0.0.9:21120", &near).unwrap();
        assert_eq!(known.identity, b"signed");
        assert_eq!(
            known.addresses,
            ["1.2.3.4:21120", "10.0.0.2:21120", "26.0.0.9:21120"]
        );
    }

    #[test]
    fn only_addresses_that_lead_to_the_machine_are_kept() {
        let named = serde_json::json!([
            "192.168.1.5:21120",
            "127.0.0.1:21120",
            "169.254.1.1:21120",
            "[fe80::1]:21120",
            "[2001:db8::1]:21120",
            "[fd00::1]:21120",
            "not an address",
            7
        ]);
        verified("12345", b"signed");
        let keep = to_remember("12345", Some(&named));
        assert_eq!(
            keep[0].1,
            "192.168.1.5:21120,[2001:db8::1]:21120,[fd00::1]:21120"
        );
        assert_eq!(keep[1].1, crate::encode64(b"signed"));
        assert_eq!(to_remember("67890", Some(&named)).len(), 1);
        assert!(to_remember("12345", None).is_empty());
    }
}

#[cfg(test)]
#[cfg(not(any(target_os = "android", target_os = "ios")))]
mod handshake_tests {
    use super::*;
    use crate::client::Client;
    use base::message_proto::{message, Message, PublicKey};
    use hbb_common::{
        protobuf::Message as _,
        rendezvous_proto::IdPk,
        sodiumoxide::crypto::sign::{self, SecretKey},
    };

    fn vouch(id: &str, pk: Vec<u8>, server: &SecretKey) -> Vec<u8> {
        let id_pk = IdPk {
            id: id.to_owned(),
            pk: pk.into(),
            ..Default::default()
        };
        sign::sign(&id_pk.write_to_bytes().unwrap(), server)
    }

    /// The whole way over a loopback port: only the machine that the server once introduced is
    /// accepted, always encrypted, and it takes nobody in without that.
    #[tokio::test]
    async fn a_known_machine_is_reached_without_the_server() {
        tokio::spawn(serve(crate::server::new_for_test()));
        for _ in 0..50 {
            if LISTENING.load(Ordering::Relaxed) {
                break;
            }
            sleep(0.1).await;
        }
        let here = format!("127.0.0.1:{PORT}");
        let (server_pk, server_sk) = sign::gen_keypair();
        let key = crate::encode64(server_pk.0);
        let id = Config::get_id();
        let known = |identity| Known {
            identity,
            addresses: vec!["127.0.0.1:9".to_owned(), here.clone()],
        };

        let identity = vouch(&id, Config::get_key_pair().1, &server_sk);
        let (mut stream, pk) = Client::dial_known(&id, &key, known(identity)).await.unwrap();
        assert!(stream.is_secured());
        assert_eq!(pk, Some(Config::get_key_pair().1));
        let first = stream.next_timeout(5000).await.unwrap().unwrap();
        let first = Message::parse_from_bytes(&first).unwrap();
        assert!(matches!(first.union, Some(message::Union::Hash(_))));

        // Another machine that took over the address.
        let other = vouch(&id, sign::gen_keypair().0 .0.to_vec(), &server_sk);
        assert!(Client::dial_known(&id, &key, known(other)).await.is_err());

        // A viewer who declines to encrypt.
        let mut plain = dial(&here).await.unwrap();
        plain.next_timeout(5000).await.unwrap().unwrap();
        let mut msg = Message::new();
        msg.set_public_key(PublicKey::new());
        plain.send(&msg).await.unwrap();
        assert!(!matches!(plain.next_timeout(5000).await, Some(Ok(_))));
    }
}
