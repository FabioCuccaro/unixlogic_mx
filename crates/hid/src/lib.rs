//! Finds the mouse among the hidraw nodes and carries HID++ reports to it.

mod discovery;
mod transport;

pub use discovery::{HidId, MouseNode, find_mouse};
pub use transport::HidrawChannel;

/// HID++ device index of a mouse connected directly over Bluetooth.
pub const BLUETOOTH_DEVICE_INDEX: u8 = 0xFF;
