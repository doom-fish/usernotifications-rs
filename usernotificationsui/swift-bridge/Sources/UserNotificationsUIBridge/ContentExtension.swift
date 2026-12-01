import UserNotificationsUIABI
import AppKit
import Foundation
import UserNotifications
import UserNotificationsUI

private let UNR_OK: Int32 = 0
private let UNR_INVALID_ARGUMENT: Int32 = -1

private func un_retain<T: AnyObject>(_ object: T) -> UnsafeMutableRawPointer {
    Unmanaged.passRetained(object).toOpaque()
}

private func un_borrow<T: AnyObject>(_ ptr: UnsafeMutableRawPointer) -> T {
    Unmanaged<T>.fromOpaque(ptr).takeUnretainedValue()
}

private func un_write_error(_ errorOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?, _ message: String) {
    errorOut?.pointee = message.withCString { strdup($0) }
}

private func un_release_binary(_ buffer: UnsafeMutablePointer<UNBufferRaw>?) {
    guard let buffer else { return }
    buffer.pointee.release?(buffer)
}

public typealias UNContentExtensionNotificationCallback =
    @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<UNBufferRaw>?) -> Void
public typealias UNContentExtensionResponseCallback =
    @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<UNBufferRaw>?) -> UInt64
public typealias UNContentExtensionSimpleCallback =
    @convention(c) (UnsafeMutableRawPointer?) -> Void

private final class UNRustContentExtensionContextBox: NSObject {
    var notificationActions: [UNNotificationAction] = []
}

@_cdecl("un_content_extension_context_create")
public func un_content_extension_context_create(
    _ outContext: UnsafeMutablePointer<UnsafeMutableRawPointer?>
) -> Int32 {
    outContext.pointee = un_retain(UNRustContentExtensionContextBox())
    return UNR_OK
}

private func un_content_extension_context_box(
    _ ptr: UnsafeMutableRawPointer?
) -> UNRustContentExtensionContextBox? {
    guard let ptr else {
        return nil
    }
    let box: UNRustContentExtensionContextBox = un_borrow(ptr)
    return box
}

@_cdecl("un_content_extension_context_set_notification_actions")
public func un_content_extension_context_set_notification_actions(
    _ contextPtr: UnsafeMutableRawPointer?,
    _ actionsBinary: UnsafePointer<UNBufferRaw>?,
    _ errorOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?
) -> Int32 {
    guard let box = un_content_extension_context_box(contextPtr) else {
        un_write_error(errorOut, "notification content extension context must not be null")
        return UNR_INVALID_ARGUMENT
    }

    guard let actions = un_actions_decode(actionsBinary, errorOut) else {
        return UNR_INVALID_ARGUMENT
    }
    let array = Unmanaged<NSArray>.fromOpaque(actions).takeRetainedValue()
    box.notificationActions = array.compactMap { $0 as? UNNotificationAction }
    return UNR_OK
}

@_cdecl("un_content_extension_context_get_notification_actions_binary")
public func un_content_extension_context_get_notification_actions_binary(
    _ contextPtr: UnsafeMutableRawPointer?,
    _ errorOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?
) -> UnsafeMutablePointer<UNBufferRaw>? {
    guard let box = un_content_extension_context_box(contextPtr) else {
        un_write_error(errorOut, "notification content extension context must not be null")
        return nil
    }

    return un_actions_encode(Unmanaged.passUnretained(box.notificationActions as NSArray).toOpaque())
}

@_cdecl("un_content_extension_context_perform_default_action")
public func un_content_extension_context_perform_default_action(
    _ contextPtr: UnsafeMutableRawPointer?
) {
    guard un_content_extension_context_box(contextPtr) != nil else { return }
}

@_cdecl("un_content_extension_context_dismiss")
public func un_content_extension_context_dismiss(_ contextPtr: UnsafeMutableRawPointer?) {
    guard un_content_extension_context_box(contextPtr) != nil else { return }
}

@_cdecl("un_content_extension_context_media_playing_started")
public func un_content_extension_context_media_playing_started(
    _ contextPtr: UnsafeMutableRawPointer?
) {
    guard un_content_extension_context_box(contextPtr) != nil else { return }
}

@_cdecl("un_content_extension_context_media_playing_paused")
public func un_content_extension_context_media_playing_paused(
    _ contextPtr: UnsafeMutableRawPointer?
) {
    guard un_content_extension_context_box(contextPtr) != nil else { return }
}

private final class UNRustNotificationContentExtensionHost: NSObject, UNNotificationContentExtension {
    let notificationCallback: UNContentExtensionNotificationCallback?
    let responseCallback: UNContentExtensionResponseCallback?
    let mediaPlayCallback: UNContentExtensionSimpleCallback?
    let mediaPauseCallback: UNContentExtensionSimpleCallback?
    let userInfo: UnsafeMutableRawPointer?
    var storedButtonType: UNNotificationContentExtensionMediaPlayPauseButtonType = .none
    var storedButtonFrame: CGRect = .zero
    var storedTintColor: NSColor?

    init(
        notificationCallback: UNContentExtensionNotificationCallback?,
        responseCallback: UNContentExtensionResponseCallback?,
        mediaPlayCallback: UNContentExtensionSimpleCallback?,
        mediaPauseCallback: UNContentExtensionSimpleCallback?,
        userInfo: UnsafeMutableRawPointer?
    ) {
        self.notificationCallback = notificationCallback
        self.responseCallback = responseCallback
        self.mediaPlayCallback = mediaPlayCallback
        self.mediaPauseCallback = mediaPauseCallback
        self.userInfo = userInfo
        super.init()
    }

    func notify(_ buffer: UnsafeMutablePointer<UNBufferRaw>) {
        defer { un_release_binary(buffer) }
        notificationCallback?(userInfo, buffer)
    }

    func respond(_ buffer: UnsafeMutablePointer<UNBufferRaw>) -> UInt64 {
        defer { un_release_binary(buffer) }
        guard let responseCallback else {
            return UInt64(UNNotificationContentExtensionResponseOption.dismissAndForwardAction.rawValue)
        }
        return responseCallback(userInfo, buffer)
    }

    func didReceive(_ notification: UNNotification) {
        notify(un_notification_encode(Unmanaged.passUnretained(notification).toOpaque()))
    }

    func didReceive(
        _ response: UNNotificationResponse,
        completionHandler completion: @escaping (UNNotificationContentExtensionResponseOption) -> Void
    ) {
        let optionRaw = respond(un_response_encode(Unmanaged.passUnretained(response).toOpaque()))
        completion(UNNotificationContentExtensionResponseOption(rawValue: UInt(optionRaw)) ?? .dismissAndForwardAction)
    }

    var mediaPlayPauseButtonType: UNNotificationContentExtensionMediaPlayPauseButtonType {
        storedButtonType
    }

    var mediaPlayPauseButtonFrame: CGRect {
        storedButtonFrame
    }

    var mediaPlayPauseButtonTintColor: NSColor {
        storedTintColor ?? .controlAccentColor
    }

    func mediaPlay() {
        mediaPlayCallback?(userInfo)
    }

    func mediaPause() {
        mediaPauseCallback?(userInfo)
    }
}

private func un_content_extension_host(
    _ ptr: UnsafeMutableRawPointer?
) -> UNRustNotificationContentExtensionHost? {
    guard let ptr else {
        return nil
    }
    let host: UNRustNotificationContentExtensionHost = un_borrow(ptr)
    return host
}

@_cdecl("un_content_extension_simulator_create")
public func un_content_extension_simulator_create(
    _ notificationCallback: UNContentExtensionNotificationCallback?,
    _ responseCallback: UNContentExtensionResponseCallback?,
    _ mediaPlayCallback: UNContentExtensionSimpleCallback?,
    _ mediaPauseCallback: UNContentExtensionSimpleCallback?,
    _ userInfo: UnsafeMutableRawPointer?,
    _ outSimulator: UnsafeMutablePointer<UnsafeMutableRawPointer?>,
    _ errorOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?
) -> Int32 {
    outSimulator.pointee = un_retain(UNRustNotificationContentExtensionHost(
        notificationCallback: notificationCallback,
        responseCallback: responseCallback,
        mediaPlayCallback: mediaPlayCallback,
        mediaPauseCallback: mediaPauseCallback,
        userInfo: userInfo
    ))
    return UNR_OK
}

@_cdecl("un_content_extension_simulator_set_media_play_pause_button_type")
public func un_content_extension_simulator_set_media_play_pause_button_type(
    _ simulatorPtr: UnsafeMutableRawPointer?,
    _ buttonType: UInt64
) {
    guard let host = un_content_extension_host(simulatorPtr) else {
        return
    }
    host.storedButtonType = UNNotificationContentExtensionMediaPlayPauseButtonType(rawValue: UInt(buttonType))
        ?? .none
}

@_cdecl("un_content_extension_simulator_get_media_play_pause_button_type")
public func un_content_extension_simulator_get_media_play_pause_button_type(
    _ simulatorPtr: UnsafeMutableRawPointer?
) -> UInt64 {
    return UInt64(un_content_extension_host(simulatorPtr)?.storedButtonType.rawValue ?? 0)
}

@_cdecl("un_content_extension_simulator_set_media_play_pause_button_frame")
public func un_content_extension_simulator_set_media_play_pause_button_frame(
    _ simulatorPtr: UnsafeMutableRawPointer?,
    _ x: Double,
    _ y: Double,
    _ width: Double,
    _ height: Double
) {
    un_content_extension_host(simulatorPtr)?.storedButtonFrame = CGRect(
        x: x,
        y: y,
        width: width,
        height: height
    )
}

@_cdecl("un_content_extension_simulator_get_media_play_pause_button_frame")
public func un_content_extension_simulator_get_media_play_pause_button_frame(
    _ simulatorPtr: UnsafeMutableRawPointer?,
    _ x: UnsafeMutablePointer<Double>,
    _ y: UnsafeMutablePointer<Double>,
    _ width: UnsafeMutablePointer<Double>,
    _ height: UnsafeMutablePointer<Double>
) {
    let frame = un_content_extension_host(simulatorPtr)?.storedButtonFrame ?? .zero
    x.pointee = frame.origin.x
    y.pointee = frame.origin.y
    width.pointee = frame.size.width
    height.pointee = frame.size.height
}

@_cdecl("un_content_extension_simulator_set_media_play_pause_button_tint_color")
public func un_content_extension_simulator_set_media_play_pause_button_tint_color(
    _ simulatorPtr: UnsafeMutableRawPointer?,
    _ red: Double,
    _ green: Double,
    _ blue: Double,
    _ alpha: Double
) {
    un_content_extension_host(simulatorPtr)?.storedTintColor = NSColor(
        calibratedRed: red,
        green: green,
        blue: blue,
        alpha: alpha
    )
}

@_cdecl("un_content_extension_simulator_get_media_play_pause_button_tint_color")
public func un_content_extension_simulator_get_media_play_pause_button_tint_color(
    _ simulatorPtr: UnsafeMutableRawPointer?,
    _ red: UnsafeMutablePointer<Double>,
    _ green: UnsafeMutablePointer<Double>,
    _ blue: UnsafeMutablePointer<Double>,
    _ alpha: UnsafeMutablePointer<Double>
) -> Bool {
    guard let color = un_content_extension_host(simulatorPtr)?.storedTintColor else {
        return false
    }
    let converted = color.usingColorSpace(.deviceRGB) ?? color
    red.pointee = Double(converted.redComponent)
    green.pointee = Double(converted.greenComponent)
    blue.pointee = Double(converted.blueComponent)
    alpha.pointee = Double(converted.alphaComponent)
    return true
}

@_cdecl("un_content_extension_simulator_receive_notification_binary")
public func un_content_extension_simulator_receive_notification_binary(
    _ simulatorPtr: UnsafeMutableRawPointer?,
    _ notificationBinary: UnsafePointer<UNBufferRaw>?,
    _ errorOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?
) -> Int32 {
    guard let host = un_content_extension_host(simulatorPtr) else {
        un_write_error(errorOut, "notification content extension simulator must not be null")
        return UNR_INVALID_ARGUMENT
    }

    guard let buffer = un_notification_binary_copy(notificationBinary, errorOut) else {
        return UNR_INVALID_ARGUMENT
    }
    host.notify(buffer)
    return UNR_OK
}

@_cdecl("un_content_extension_simulator_receive_response_binary")
public func un_content_extension_simulator_receive_response_binary(
    _ simulatorPtr: UnsafeMutableRawPointer?,
    _ responseBinary: UnsafePointer<UNBufferRaw>?,
    _ outOption: UnsafeMutablePointer<UInt64>,
    _ errorOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?
) -> Int32 {
    guard let host = un_content_extension_host(simulatorPtr) else {
        un_write_error(errorOut, "notification content extension simulator must not be null")
        return UNR_INVALID_ARGUMENT
    }

    guard let buffer = un_response_binary_copy(responseBinary, errorOut) else {
        return UNR_INVALID_ARGUMENT
    }
    outOption.pointee = host.respond(buffer)
    return UNR_OK
}

@_cdecl("un_content_extension_simulator_media_play")
public func un_content_extension_simulator_media_play(_ simulatorPtr: UnsafeMutableRawPointer?) {
    un_content_extension_host(simulatorPtr)?.mediaPlay()
}

@_cdecl("un_content_extension_simulator_media_pause")
public func un_content_extension_simulator_media_pause(_ simulatorPtr: UnsafeMutableRawPointer?) {
    un_content_extension_host(simulatorPtr)?.mediaPause()
}
