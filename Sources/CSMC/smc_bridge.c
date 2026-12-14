#include "smc_bridge.h"
#include <string.h>
#include <stdio.h>

static uint32_t str_to_uint32(const char *str) {
    return ((uint32_t)(uint8_t)str[0] << 24) |
           ((uint32_t)(uint8_t)str[1] << 16) |
           ((uint32_t)(uint8_t)str[2] << 8)  |
           ((uint32_t)(uint8_t)str[3]);
}

static void uint32_to_str(uint32_t val, char *out) {
    out[0] = (char)((val >> 24) & 0xFF);
    out[1] = (char)((val >> 16) & 0xFF);
    out[2] = (char)((val >> 8)  & 0xFF);
    out[3] = (char)(val & 0xFF);
    out[4] = '\0';
}

static kern_return_t smc_call(io_connect_t conn, uint32_t selector, SMCKeyData_t *input, SMCKeyData_t *output) {
    size_t inputSize = sizeof(SMCKeyData_t);
    size_t outputSize = sizeof(SMCKeyData_t);
    return IOConnectCallStructMethod(conn, selector, input, inputSize, output, &outputSize);
}

int smc_open(io_connect_t *conn) {
    if (!conn) return -1;
    *conn = 0;

    CFMutableDictionaryRef matchingDictionary = IOServiceMatching("AppleSMC");
    if (!matchingDictionary) return -2;

    io_iterator_t iterator = 0;
    kern_return_t result = IOServiceGetMatchingServices(kIOMainPortDefault, matchingDictionary, &iterator);
    if (result != KERN_SUCCESS) {
        return (int)result;
    }

    io_object_t device = IOIteratorNext(iterator);
    IOObjectRelease(iterator);

    if (device == 0) {
        return -3; // No AppleSMC service found
    }

    result = IOServiceOpen(device, mach_task_self(), 0, conn);
    IOObjectRelease(device);

    return (int)result;
}

int smc_close(io_connect_t conn) {
    if (conn == 0) return 0;
    return (int)IOServiceClose(conn);
}

int smc_get_key_info(io_connect_t conn, const char *key, uint32_t *dataSizeOut, char *dataTypeOut) {
    if (!key || strlen(key) != 4) return -1;

    SMCKeyData_t input;
    SMCKeyData_t output;
    memset(&input, 0, sizeof(input));
    memset(&output, 0, sizeof(output));

    input.key = str_to_uint32(key);
    input.data8 = SMC_CMD_READ_KEYINFO;

    kern_return_t kr = smc_call(conn, KERNEL_INDEX_SMC, &input, &output);
    if (kr != KERN_SUCCESS) {
        return (int)kr;
    }
    if (output.result != 0) {
        return (int)(uint8_t)output.result;
    }

    if (dataSizeOut) {
        *dataSizeOut = output.keyInfo.dataSize;
    }
    if (dataTypeOut) {
        uint32_to_str(output.keyInfo.dataType, dataTypeOut);
    }
    return 0;
}

int smc_read_key(io_connect_t conn, const char *key, SMCVal_t *val) {
    if (!key || strlen(key) != 4 || !val) return -1;
    memset(val, 0, sizeof(SMCVal_t));
    memcpy(val->key, key, 4);
    val->key[4] = '\0';

    SMCKeyData_t input;
    SMCKeyData_t output;
    memset(&input, 0, sizeof(input));
    memset(&output, 0, sizeof(output));

    input.key = str_to_uint32(key);
    input.data8 = SMC_CMD_READ_KEYINFO;

    kern_return_t kr = smc_call(conn, KERNEL_INDEX_SMC, &input, &output);
    if (kr != KERN_SUCCESS) return (int)kr;
    if (output.result != 0) return (int)(uint8_t)output.result;

    val->dataSize = output.keyInfo.dataSize;
    uint32_to_str(output.keyInfo.dataType, val->dataType);

    if (val->dataSize > sizeof(val->bytes)) {
        return -4;
    }

    input.keyInfo.dataSize = val->dataSize;
    input.data8 = SMC_CMD_READ_BYTES;
    memset(&output, 0, sizeof(output));

    kr = smc_call(conn, KERNEL_INDEX_SMC, &input, &output);
    if (kr != KERN_SUCCESS) return (int)kr;
    if (output.result != 0) return (int)(uint8_t)output.result;

    memcpy(val->bytes, output.bytes, val->dataSize);
    return 0;
}

int smc_write_key(io_connect_t conn, const char *key, const uint8_t *bytes, uint32_t dataSize) {
    if (!key || strlen(key) != 4 || !bytes || dataSize == 0 || dataSize > 32) return -1;

    SMCKeyData_t input;
    SMCKeyData_t output;
    memset(&input, 0, sizeof(input));
    memset(&output, 0, sizeof(output));

    // Query keyInfo first to validate the key exists
    input.key = str_to_uint32(key);
    input.data8 = SMC_CMD_READ_KEYINFO;
    kern_return_t kr = smc_call(conn, KERNEL_INDEX_SMC, &input, &output);
    if (kr != KERN_SUCCESS) return (int)kr;
    if (output.result != 0) return (int)(uint8_t)output.result;

    if (output.keyInfo.dataSize != dataSize) {
        return -5; // Size mismatch
    }

    memset(&input, 0, sizeof(input));
    memset(&output, 0, sizeof(output));
    input.key = str_to_uint32(key);
    input.data8 = SMC_CMD_WRITE_BYTES;
    input.keyInfo.dataSize = dataSize;
    memcpy(input.bytes, bytes, dataSize);

    kr = smc_call(conn, KERNEL_INDEX_SMC, &input, &output);
    if (kr != KERN_SUCCESS) return (int)kr;
    if (output.result != 0) return (int)(uint8_t)output.result;

    return 0;
}
