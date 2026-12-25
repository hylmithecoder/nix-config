// laptop-health: baca suhu dan kondisi baterai dari sysfs serta sisa storage,
// lalu tulis satu baris JSON per interval ke stdout. Dibaca oleh
// services/LaptopHealth.qml.
//
//   laptop-health [--interval DETIK] [--storage-min GB] [--once]

#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <optional>
#include <sstream>
#include <string>
#include <thread>
#include <vector>

#include <sys/statvfs.h>

namespace fs = std::filesystem;
using Clock = std::chrono::steady_clock;

namespace {

std::optional<std::string> readLine(const fs::path& path) {
    std::ifstream file(path);
    std::string line;
    if (!file || !std::getline(file, line)) return std::nullopt;
    return line;
}

std::optional<double> readNumber(const fs::path& path) {
    const auto line = readLine(path);
    if (!line) return std::nullopt;
    char* end = nullptr;
    const double value = std::strtod(line->c_str(), &end);
    if (end == line->c_str()) return std::nullopt;
    return value;
}

std::vector<fs::path> children(const fs::path& dir) {
    std::vector<fs::path> result;
    std::error_code ec;
    for (fs::directory_iterator it(dir, ec), end; !ec && it != end; it.increment(ec))
        result.push_back(it->path());
    std::sort(result.begin(), result.end());
    return result;
}

enum Level { Normal = 0, Warning = 1, Critical = 2 };

// Sensor hwmon dicari lewat nama driver karena nomor hwmonN bisa berubah
// setiap boot.
class Sensor {
public:
    Sensor(std::string key, std::vector<std::string> drivers, double warn = 0, double crit = 0)
        : key_(std::move(key)), drivers_(std::move(drivers)), warn_(warn), crit_(crit) {}

    void update(Clock::time_point now) {
        value_ = readTemperature();
        if (!value_) {
            input_ = findInput();
            value_ = readTemperature();
        }
        updateLevel(now);
    }

    const std::string& key() const { return key_; }
    std::optional<double> value() const { return value_; }
    Level level() const { return level_; }

private:
    // Lonjakan boost sesaat itu normal, jadi suhu harus bertahan dulu.
    static constexpr std::chrono::seconds kWarnHold{10};
    static constexpr std::chrono::seconds kCritHold{4};
    static constexpr double kHysteresis = 5;

    std::optional<double> readTemperature() const {
        if (input_.empty()) return std::nullopt;
        const auto milli = readNumber(input_);
        if (!milli) return std::nullopt;
        return *milli / 1000.0;
    }

    fs::path findInput() const {
        const auto dirs = children("/sys/class/hwmon");
        for (const auto& driver : drivers_)
            for (const auto& dir : dirs)
                if (readLine(dir / "name") == driver && readNumber(dir / "temp1_input"))
                    return dir / "temp1_input";
        return {};
    }

    static bool held(std::optional<Clock::time_point>& since, bool above,
                     Clock::time_point now, std::chrono::seconds hold) {
        if (!above) {
            since.reset();
            return false;
        }
        if (!since) since = now;
        return now - *since >= hold;
    }

    void updateLevel(Clock::time_point now) {
        if (warn_ <= 0) return;
        if (!value_) {
            level_ = Normal;
            warnSince_.reset();
            critSince_.reset();
            return;
        }
        const bool warnHeld = held(warnSince_, *value_ >= warn_, now, kWarnHold);
        const bool critHeld = held(critSince_, *value_ >= crit_, now, kCritHold);

        if (critHeld) level_ = Critical;
        else if (level_ == Critical && *value_ < crit_ - kHysteresis) level_ = Warning;

        if (level_ == Normal && warnHeld) level_ = Warning;
        else if (level_ == Warning && *value_ < warn_ - kHysteresis) level_ = Normal;
    }

    std::string key_;
    std::vector<std::string> drivers_;
    double warn_;
    double crit_;
    fs::path input_;
    std::optional<double> value_;
    std::optional<Clock::time_point> warnSince_;
    std::optional<Clock::time_point> critSince_;
    Level level_ = Normal;
};

struct Battery {
    std::optional<double> health;
    std::optional<double> cycles;
};

Battery readBattery() {
    for (const auto& dir : children("/sys/class/power_supply")) {
        if (readLine(dir / "type") != "Battery" || readLine(dir / "scope") == "Device") continue;
        Battery battery;
        for (const std::string unit : {"charge", "energy"}) {
            const auto full = readNumber(dir / (unit + "_full"));
            const auto design = readNumber(dir / (unit + "_full_design"));
            if (full && design && *design > 0) {
                battery.health = *full / *design * 100.0;
                break;
            }
        }
        battery.cycles = readNumber(dir / "cycle_count");
        return battery;
    }
    return {};
}

// Sisa ruang di partisi tempat $HOME, dalam satuan 1024^3 seperti lsblk
// dan angka RAM di popup yang sama.
class Storage {
public:
    explicit Storage(double minimum) : minimum_(minimum) {
        const char* home = std::getenv("HOME");
        path_ = home && *home ? home : "/";
    }

    void update() {
        struct statvfs info {};
        if (statvfs(path_.c_str(), &info) != 0) {
            free_.reset();
            total_.reset();
            low_ = false;
            return;
        }
        // f_bavail, bukan f_bfree: tidak menghitung jatah khusus root.
        const double block = static_cast<double>(info.f_frsize);
        free_ = static_cast<double>(info.f_bavail) * block / kGiB;
        total_ = static_cast<double>(info.f_blocks) * block / kGiB;
        if (*free_ < minimum_) low_ = true;
        else if (*free_ >= minimum_ + kHysteresis) low_ = false;
    }

    std::optional<double> free() const { return free_; }
    std::optional<double> total() const { return total_; }
    bool low() const { return low_; }

private:
    // Supaya peringatan tidak kedip saat sisanya naik turun di sekitar batas.
    static constexpr double kHysteresis = 0.5;
    static constexpr double kGiB = 1024.0 * 1024.0 * 1024.0;

    std::string path_;
    double minimum_;
    std::optional<double> free_;
    std::optional<double> total_;
    bool low_ = false;
};

std::string number(std::optional<double> value) {
    if (!value) return "null";
    std::ostringstream out;
    out << std::fixed << std::setprecision(1) << *value;
    return out.str();
}

}  // namespace

int main(int argc, char** argv) {
    int interval = 2;
    double storageMin = 5;
    bool once = false;
    for (int i = 1; i < argc; ++i) {
        const std::string arg = argv[i];
        if (arg == "--once") {
            once = true;
        } else if (arg == "--interval" && i + 1 < argc) {
            interval = std::clamp(std::atoi(argv[++i]), 1, 60);
        } else if (arg == "--storage-min" && i + 1 < argc) {
            storageMin = std::max(std::atof(argv[++i]), 0.0);
        } else {
            std::cerr << "usage: laptop-health [--interval SECONDS] [--storage-min GB] [--once]\n";
            return 2;
        }
    }

    // GPU menyatu dengan CPU (APU), jadi peringatannya cukup dari CPU.
    std::vector<Sensor> sensors{
        {"cpu", {"k10temp", "coretemp", "zenpower"}, 85, 95},
        {"ssd", {"nvme"}, 70, 80},
        {"gpu", {"amdgpu"}},
        {"wifi", {"ath11k_hwmon", "iwlwifi_1"}},
    };

    Storage storage(storageMin);

    while (true) {
        const auto now = Clock::now();
        const Sensor* hottest = nullptr;
        std::ostringstream out;
        out << '{';
        for (auto& sensor : sensors) {
            sensor.update(now);
            out << '"' << sensor.key() << "\":" << number(sensor.value()) << ',';
            if (sensor.level() != Normal && (!hottest || sensor.level() > hottest->level()))
                hottest = &sensor;
        }
        const Battery battery = readBattery();
        storage.update();
        out << "\"storageFree\":" << number(storage.free())
            << ",\"storageTotal\":" << number(storage.total())
            << ",\"storageLow\":" << (storage.low() ? "true" : "false") << ',';
        out << "\"batteryHealth\":" << number(battery.health)
            << ",\"batteryCycles\":" << number(battery.cycles)
            << ",\"level\":" << (hottest ? hottest->level() : Normal)
            << ",\"source\":\"" << (hottest ? hottest->key() : "") << "\"}";

        // Berhenti kalau pembacanya (Quickshell) sudah tidak ada.
        if (!(std::cout << out.str() << std::endl)) return 0;
        if (once) return 0;
        std::this_thread::sleep_for(std::chrono::seconds(interval));
    }
}
