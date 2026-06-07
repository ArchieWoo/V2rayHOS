#pragma once

#include <cstdint>
#include <mutex>
#include <string>
#include <thread>

class CoreEngine {
public:
    ~CoreEngine();

    std::string Start(const std::string &config, int32_t tunFd);
    std::string Stop();
    bool IsRunning() const;
    bool IsCoreLinked() const;

private:
    std::string lastConfig_;
    int32_t lastTunFd_ = -1;
    bool running_ = false;
    int32_t lastExitCode_ = 0;
    mutable std::mutex mutex_;
    std::thread tunnelThread_;
};
