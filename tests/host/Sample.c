// 从进程外采样，避免向上游示例注入测量代码
#include <libproc.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

// 在启动后2、5、10秒读取同一进程的累计计数
int main(int argc, char **argv) {
    if (argc != 2) return 2;
    char *end;
    long pid = strtol(argv[1], &end, 10);
    if (*end || pid <= 0 || pid > INT32_MAX) return 2;
    const unsigned times[] = {0, 2, 5, 10};
    for (int i = 1; i <= 3; ++i) {
        unsigned delay = times[i] - times[i - 1];
        while ((delay = sleep(delay)) != 0) {}
        struct rusage_info_v2 r = {0};
        if (proc_pid_rusage((int)pid, RUSAGE_INFO_V2, (rusage_info_t *)&r)) {
            perror("proc_pid_rusage");
            return 1;
        }
        printf("%u,%llu,%llu,%llu\n", times[i], r.ri_phys_footprint,
               r.ri_resident_size, r.ri_user_time + r.ri_system_time);
    }
}
