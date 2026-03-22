#ifndef SHOEBILL_SWIFT_HELPERS_H
#define SHOEBILL_SWIFT_HELPERS_H

#include <string.h>
#include "../core/shoebill.h"

static inline void shoebill_config_set_scsi_path(shoebill_config_t *config, int index, const char *path) {
    if (index >= 0 && index < 7)
        config->scsi_devices[index].path = path;
}

static inline const char* shoebill_config_get_error(shoebill_config_t *config) {
    return config->error_msg;
}

static inline void shoebill_config_set_pram(shoebill_config_t *config, const uint8_t *pram_data) {
    memcpy(config->pram, pram_data, 256);
}

static inline void shoebill_config_get_pram(const shoebill_config_t *config, uint8_t *out) {
    memcpy(out, config->pram, 256);
}

static inline uint8_t shoebill_config_pram_byte(const shoebill_config_t *config, int offset) {
    if (offset >= 0 && offset < 256)
        return config->pram[offset];
    return 0;
}

#endif
