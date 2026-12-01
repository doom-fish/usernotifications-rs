import UserNotificationsABI
import Foundation
import UserNotifications

@_cdecl("un_notification_encode")
public func un_notification_encode(_ notification: UnsafeMutableRawPointer) -> UnsafeMutablePointer<UNBufferRaw> {
    let notification: UNNotification = un_borrow(notification)
    return un_encode_binary(un_notification_payload(notification))
}

@_cdecl("un_response_encode")
public func un_response_encode(_ response: UnsafeMutableRawPointer) -> UnsafeMutablePointer<UNBufferRaw> {
    let response: UNNotificationResponse = un_borrow(response)
    return un_encode_binary(un_response_payload(response))
}

@_cdecl("un_notification_binary_copy")
public func un_notification_binary_copy(
    _ binary: UnsafePointer<UNBufferRaw>?,
    _ errorOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?
) -> UnsafeMutablePointer<UNBufferRaw>? {
    do {
        return un_encode_binary(try un_decode_binary(binary, as: UNNotificationPayload.self))
    } catch {
        un_write_error(errorOut, error: error)
        return nil
    }
}

@_cdecl("un_response_binary_copy")
public func un_response_binary_copy(
    _ binary: UnsafePointer<UNBufferRaw>?,
    _ errorOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?
) -> UnsafeMutablePointer<UNBufferRaw>? {
    do {
        return un_encode_binary(try un_decode_binary(binary, as: UNNotificationResponsePayload.self))
    } catch {
        un_write_error(errorOut, error: error)
        return nil
    }
}

@_cdecl("un_actions_decode")
public func un_actions_decode(
    _ binary: UnsafePointer<UNBufferRaw>?,
    _ errorOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?
) -> UnsafeMutableRawPointer? {
    do {
        let actions = try un_decode_binary(binary, as: [UNNotificationActionPayload].self).map(un_make_action)
        return un_retain(actions as NSArray)
    } catch {
        un_write_error(errorOut, error: error)
        return nil
    }
}

@_cdecl("un_actions_encode")
public func un_actions_encode(_ actions: UnsafeMutableRawPointer) -> UnsafeMutablePointer<UNBufferRaw> {
    let actions: NSArray = un_borrow(actions)
    return un_encode_binary(actions.compactMap { $0 as? UNNotificationAction }.map { un_action_payload($0) })
}
