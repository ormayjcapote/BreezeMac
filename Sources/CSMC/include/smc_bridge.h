#ifndef SMC_BRIDGE_H
#define SMC_BRIDGE_H

#include <stdint.h>
#include <IOKit/IOKitLib.h>

#ifdef __cplusplus
extern "C" {
#endif

#define KERNEL_INDEX_SMC      2

#define SMC_CMD_READ_BYTES    5
#define SMC_CMD_WRITE_BYTES   6
#define SMC_CMD_READ_INDEX    8
#define SMC_CMD_READ_KEYINFO  9
#define SMC_CMD_READ_PLIMIT   11
#define SMC_CMD_READ_VERS     12

typedef struct {
    char major;
    char minor;
    char build;
    char reserved[1];
    uint16_t release;
} SMCKeyData_vers_t;

typedef struct {
    uint16_t version;
    uint16_t length;
    uint32_t cpuPLimit;
    uint32_t gpuPLimit;
    uint32_t memPLimit;
} SMCKeyData_pLimitData_t;

typedef struct {
    uint32_t dataSize;
    uint32_t dataType;
    char dataAttributes;
} SMCKeyData_keyInfo_t;

typedef uint8_t SMCBytes_t[32];

typedef struct {
    uint32_t key;
    SMCKeyData_vers_t vers;
    SMCKeyData_pLimitData_t pLimitData;
    SMCKeyData_keyInfo_t keyInfo;
    char result;
    char status;
    char data8;
    uint32_t data32;
    SMCBytes_t bytes;
} SMCKeyData_t;

_Static_assert(sizeof(SMCKeyData_t) == 80, "SMCKeyData_t must be exactly 80 bytes for AppleSMC");

typedef struct {
    char key[5];
    uint32_t dataSize;
    char dataType[5];
    uint8_t bytes[32];
} SMCVal_t;

/// Opens a connection to the AppleSMC kernel service. Returns 0 (KERN_SUCCESS) on success.
int smc_open(io_connect_t *conn);

/// Closes an open AppleSMC connection.
int smc_close(io_connect_t conn);

/// Retrieves dataSize and 4-char dataType (null-terminated, 5 bytes buffer) for a 4-char SMC key.
/// Returns 0 on success, non-zero on error (or SMC result code).
int smc_get_key_info(io_connect_t conn, const char *key, uint32_t *dataSizeOut, char *dataTypeOut);

/// Reads a 4-char SMC key value into `val`. Returns 0 on success.
int smc_read_key(io_connect_t conn, const char *key, SMCVal_t *val);

/// Writes `dataSize` bytes to a 4-char SMC key. Requires root privileges on macOS.
/// Returns 0 on success.
int smc_write_key(io_connect_t conn, const char *key, const uint8_t *bytes, uint32_t dataSize);

#ifdef __cplusplus
}
#endif

#endif /* SMC_BRIDGE_H */
