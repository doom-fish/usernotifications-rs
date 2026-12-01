#ifndef USER_NOTIFICATIONS_UI_ABI_H
#define USER_NOTIFICATIONS_UI_ABI_H
#include <stddef.h>
#include <stdint.h>
typedef struct UNBufferRaw UNBufferRaw;
struct UNBufferRaw { const void *data; size_t size; void *owner; void (*release)(UNBufferRaw *); };
UNBufferRaw *un_notification_encode(void *notification);
UNBufferRaw *un_response_encode(void *response);
UNBufferRaw *un_notification_binary_copy(const UNBufferRaw *binary, char **error_out);
UNBufferRaw *un_response_binary_copy(const UNBufferRaw *binary, char **error_out);
void *un_actions_decode(const UNBufferRaw *binary, char **error_out);
UNBufferRaw *un_actions_encode(void *actions);
#endif
