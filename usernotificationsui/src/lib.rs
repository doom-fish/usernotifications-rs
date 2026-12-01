#![doc = include_str!("../README.md")]
#![allow(
    clippy::missing_const_for_fn,
    clippy::missing_errors_doc,
    clippy::module_name_repetitions,
    clippy::must_use_candidate
)]

/// Helpers for the `UNNotificationContentExtension` protocol and extension context APIs.
pub mod content_extension;
/// Low-level FFI bindings that back the safe `UserNotificationsUI` wrappers.
pub mod ffi;

pub use content_extension::{
    NotificationContentExtensionCallbacks, NotificationContentExtensionContext,
    NotificationContentExtensionHandler, NotificationContentExtensionMediaPlayPauseButtonType,
    NotificationContentExtensionRect, NotificationContentExtensionResponseOption,
    NotificationContentExtensionSimulator, NotificationContentExtensionTintColor,
};
