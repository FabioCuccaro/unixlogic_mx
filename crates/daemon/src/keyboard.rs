//! A virtual keyboard. Volume and media go through it too, so key repeat and
//! the on-screen display are the desktop's own.

use std::io;

use evdev::{AttributeSet, EventType, InputEvent, KeyCode, uinput::VirtualDevice};
use unixlogic_core::keys;

pub struct Keyboard(VirtualDevice);

impl Keyboard {
    pub fn new() -> io::Result<Self> {
        let codes: AttributeSet<KeyCode> = keys::all_codes().map(KeyCode::new).collect();
        VirtualDevice::builder()?
            .name("UnixLogic MX")
            .with_keys(&codes)?
            .build()
            .map(Self)
    }

    pub fn press(&mut self, codes: &[u16]) -> io::Result<()> {
        self.emit(codes.iter(), 1)
    }

    pub fn release(&mut self, codes: &[u16]) -> io::Result<()> {
        self.emit(codes.iter().rev(), 0)
    }

    fn emit<'a>(&mut self, codes: impl Iterator<Item = &'a u16>, value: i32) -> io::Result<()> {
        let events: Vec<InputEvent> = codes
            .map(|&code| InputEvent::new(EventType::KEY.0, code, value))
            .collect();
        self.0.emit(&events)
    }
}
