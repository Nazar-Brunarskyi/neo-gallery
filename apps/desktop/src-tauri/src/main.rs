// A release build is a window app, not a console one.
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

fn main() {
    neo_desktop_lib::run();
}
