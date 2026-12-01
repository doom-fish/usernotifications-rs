#![allow(clippy::missing_safety_doc)]

use core::ffi::c_char;

use crate::action::{NotificationAction, NotificationActionPayload};
pub use crate::binary::Input;
use crate::binary::{decode_binary, read};
use crate::error::{from_swift, UserNotificationsError};
use crate::ffi::abi::UNBufferRaw;
use crate::notification::{encode_notification_binary, Notification, NotificationPayload};
use crate::response::{encode_response_binary, NotificationResponse, NotificationResponsePayload};

pub unsafe fn notification(
    pointer: *const UNBufferRaw,
) -> Result<Notification, UserNotificationsError> {
    unsafe { read::<NotificationPayload>(pointer) }.map(Notification::from)
}

pub unsafe fn response(
    pointer: *const UNBufferRaw,
) -> Result<NotificationResponse, UserNotificationsError> {
    unsafe { read::<NotificationResponsePayload>(pointer) }.map(NotificationResponse::from)
}

pub fn actions(
    pointer: *mut UNBufferRaw,
) -> Result<Vec<NotificationAction>, UserNotificationsError> {
    decode_binary::<Vec<NotificationActionPayload>>(pointer)
        .map(|payloads| payloads.into_iter().map(NotificationAction::from).collect())
}

pub fn actions_binary(actions: &[NotificationAction]) -> Input {
    let payloads: Vec<NotificationActionPayload> = actions
        .iter()
        .map(NotificationActionPayload::from)
        .collect();
    Input::new(&payloads)
}

pub fn notification_binary(notification: &Notification) -> Input {
    encode_notification_binary(notification)
}

pub fn response_binary(response: &NotificationResponse) -> Input {
    encode_response_binary(response)
}

pub fn error(status: i32, message: *mut c_char) -> UserNotificationsError {
    from_swift(status, message)
}
