//! Finds the mouse among the hidraw nodes and talks HID++ to it.

mod discovery;
mod mouse;
mod session;
mod transport;

pub use discovery::{HidId, MouseNode, find_mouse};
pub use mouse::{Mouse, MouseEvent, Originals};
pub use session::{FeatureEntry, Session};
pub use transport::HidrawChannel;

pub type BoxError = Box<dyn std::error::Error + Send + Sync>;
