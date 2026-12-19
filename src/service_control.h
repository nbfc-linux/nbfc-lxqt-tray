#ifndef NBFC_LXQT_TRAY_SERVICE_CONTROL_H_
#define NBFC_LXQT_TRAY_SERVICE_CONTROL_H_

#include "nxjson.h"

int ServiceStatus(const char* socket_path, const nx_json** out, char** buf);
int SetFanSpeed(const char* socket_path, int fan, float speed);

#endif