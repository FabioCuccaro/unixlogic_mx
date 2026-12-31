use std::{
    error::Error,
    fs::{File, OpenOptions},
    future,
    io::{self, Read, Write},
    sync::atomic::{AtomicBool, Ordering},
};

use async_channel::{Receiver, Sender};
use async_io::Async;
use hidpp::{async_trait, channel::RawHidChannel};

use crate::{HidId, MouseNode};

type BoxError = Box<dyn Error + Sync + Send>;

/// A hidraw node opened for HID++ traffic.
pub struct HidrawChannel {
    io: Async<File>,
    id: HidId,
    connected: AtomicBool,
    lost: Sender<()>,
}

impl HidrawChannel {
    /// Opens the node. The receiver yields once when the mouse disconnects.
    pub fn open(node: &MouseNode) -> io::Result<(Self, Receiver<()>)> {
        let file = OpenOptions::new()
            .read(true)
            .write(true)
            .open(&node.dev_path)?;
        let (lost, lost_events) = async_channel::bounded(1);
        let channel = Self {
            io: Async::new(file)?,
            id: node.id,
            connected: AtomicBool::new(true),
            lost,
        };
        Ok((channel, lost_events))
    }

    fn mark_lost(&self) {
        self.connected.store(false, Ordering::SeqCst);
        // Full means the loss was already announced.
        let _ = self.lost.try_send(());
    }
}

#[async_trait]
impl RawHidChannel for HidrawChannel {
    fn vendor_id(&self) -> u16 {
        self.id.vendor
    }

    fn product_id(&self) -> u16 {
        self.id.product
    }

    async fn write_report(&self, src: &[u8]) -> Result<usize, BoxError> {
        Ok(self.io.write_with(|mut file| file.write(src)).await?)
    }

    async fn read_report(&self, buf: &mut [u8]) -> Result<usize, BoxError> {
        match self.io.read_with(|mut file| file.read(buf)).await {
            Ok(len) if len > 0 => Ok(len),
            // hidraw only fails a read once the device is gone, and it never
            // recovers: the trait asks to park instead of returning an error.
            _ => {
                self.mark_lost();
                future::pending().await
            }
        }
    }

    fn is_connected(&self) -> bool {
        self.connected.load(Ordering::SeqCst)
    }

    /// Over Bluetooth the 3S declares only the long report, under usage page
    /// `0xFF43`. The crate's descriptor check knows only `0xFF00` and would
    /// reject the mouse, so the answer is given here. It holds because
    /// `find_mouse` accepts this one product.
    fn supports_short_long_hidpp(&self) -> Option<(bool, bool)> {
        Some((false, true))
    }

    async fn get_report_descriptor(&self, _buf: &mut [u8]) -> Result<usize, BoxError> {
        Err("not needed: report support is declared by the transport".into())
    }
}
