#include "CoreEngine.h"

#include <sstream>

extern "C" {
#include "hev-main.h"
}

namespace {
std::string BuildHevConfig()
{
    std::ostringstream config;
    config << "tunnel:\n";
    config << "  mtu: 1500\n";
    config << "  ipv4: 10.10.0.2\n";
    config << "socks5:\n";
    config << "  port: 10808\n";
    config << "  address: 127.0.0.1\n";
    config << "  udp: 'tcp'\n";
    config << "misc:\n";
    config << "  task-stack-size: 24576\n";
    config << "  tcp-buffer-size: 4096\n";
    config << "  udp-copy-buffer-nums: 2\n";
    config << "  connect-timeout: 10000\n";
    config << "  read-write-timeout: 300000\n";
    config << "  log-level: warn\n";
    return config.str();
}
}

CoreEngine::~CoreEngine()
{
    Stop();
}

std::string CoreEngine::Start(const std::string &config, int32_t tunFd)
{
    if (tunFd < 0) {
        return "Invalid TUN fd.";
    }

    Stop();

    const std::string hevConfig = BuildHevConfig();
    {
        std::lock_guard<std::mutex> lock(mutex_);
        lastConfig_ = config;
        lastTunFd_ = tunFd;
        lastExitCode_ = 0;
        running_ = true;
    }

    tunnelThread_ = std::thread([this, hevConfig, tunFd]() {
        const auto *configBytes = reinterpret_cast<const unsigned char *>(hevConfig.c_str());
        int result = hev_socks5_tunnel_main_from_str(configBytes,
                                                     static_cast<unsigned int>(hevConfig.size()),
                                                     tunFd);
        std::lock_guard<std::mutex> lock(mutex_);
        lastExitCode_ = result;
        running_ = false;
    });

    return "TUN-to-SOCKS bridge started. Waiting for local SOCKS core 127.0.0.1:10808.";
}

std::string CoreEngine::Stop()
{
    bool shouldQuit = false;
    {
        std::lock_guard<std::mutex> lock(mutex_);
        shouldQuit = running_;
        running_ = false;
    }

    if (shouldQuit) {
        hev_socks5_tunnel_quit();
    }

    if (tunnelThread_.joinable()) {
        tunnelThread_.join();
    }

    std::lock_guard<std::mutex> lock(mutex_);
    lastConfig_.clear();
    lastTunFd_ = -1;
    return "TUN-to-SOCKS bridge stopped.";
}

bool CoreEngine::IsRunning() const
{
    std::lock_guard<std::mutex> lock(mutex_);
    return running_;
}

bool CoreEngine::IsCoreLinked() const
{
    return true;
}
