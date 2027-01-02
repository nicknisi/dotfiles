#include <stdint.h>
#include <string.h>
#include <unistd.h>

int32_t om_is_executable(const uint8_t *path, int32_t len) {
    if (!path || len <= 0 || len > 4095) return 0;
    char buf[4096];
    memcpy(buf, path, (size_t)len);
    buf[len] = '\0';
    return access(buf, X_OK) == 0 ? 1 : 0;
}
