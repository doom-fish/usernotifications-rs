# usernotificationsui

Rust bindings for the content extension API of Apple's `UserNotificationsUI` framework on macOS: a simulator and a
context for `UNNotificationContentExtension`.

The `usernotifications-rs` crate binds the `UserNotifications` framework and does not link `UserNotificationsUI`.
`UserNotificationsUI` adds methods to `NSViewController` in each process that loads it. An app extension, for example
a Quick Look extension, then cannot create its principal view controller. Use this crate only in an app or a
notification content extension that needs the content extension API.

## Installation

```toml
[dependencies]
usernotifications-rs = "0.6"
usernotificationsui-rs = "0.1"
```

## Example

| Example | Area |
| --- | --- |
| `content_extension_simulator` | `UNNotificationContentExtension` simulator and context |

```bash
cargo run -p usernotificationsui-rs --example content_extension_simulator
```
