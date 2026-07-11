#pragma once
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// MltEngine.h — MLT Framework Lifecycle Singleton
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

#include <memory>
#include <string>

namespace Mlt {
    class Profile;
    class Repository;
}

namespace belugaga {

/// Singleton managing MLT Framework initialization and global resources.
/// Must be initialized before any MLT operations and shut down on exit.
class MltEngine {
public:
    static MltEngine& instance();

    /// Initialize the MLT factory and default profile.
    /// @return true on success
    bool initialize();

    /// Clean shutdown of MLT resources.
    void shutdown();

    /// @return Whether MLT has been successfully initialized
    [[nodiscard]] bool isInitialized() const noexcept { return m_initialized; }

    /// @return The default profile (e.g., 1080p30)
    [[nodiscard]] Mlt::Profile& profile();

    /// @return MLT version string
    [[nodiscard]] std::string mltVersion() const;

    // Non-copyable, non-movable
    MltEngine(const MltEngine&) = delete;
    MltEngine& operator=(const MltEngine&) = delete;

private:
    MltEngine() = default;
    ~MltEngine();

    bool m_initialized{false};
    std::unique_ptr<Mlt::Profile> m_profile;
};

} // namespace belugaga
