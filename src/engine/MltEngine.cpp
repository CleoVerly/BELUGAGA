// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// MltEngine.cpp — MLT Framework Lifecycle Implementation
// Belugaga Video Editor
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

#include "MltEngine.h"

#include <MltFactory.h>
#include <MltProfile.h>
#include <MltRepository.h>
#include <framework/mlt_version.h>

#include <QCoreApplication>
#include <QDir>
#include <QDebug>

namespace belugaga {

MltEngine& MltEngine::instance() {
    static MltEngine s_instance;
    return s_instance;
}

MltEngine::~MltEngine() {
    shutdown();
}

bool MltEngine::initialize() {
    if (m_initialized) {
        qWarning() << "[MltEngine] Already initialized.";
        return true;
    }

    qInfo() << "[MltEngine] Initializing MLT Framework...";

    // Resolve the MLT plugin repository without hardcoding an absolute path:
    //   - Release  : plugins bundled next to the executable (<appdir>/lib/mlt)
    //   - Dev/other: fall back to the MLT_REPOSITORY env var (set by run.ps1)
    //                or MLT's built-in default when no bundle is present.
    const QString bundledRepo =
        QDir(QCoreApplication::applicationDirPath()).filePath("lib/mlt");

    if (QDir(bundledRepo).exists()) {
        qInfo() << "[MltEngine] Using bundled MLT plugins:" << bundledRepo;
        Mlt::Factory::init(bundledRepo.toUtf8().constData());
    } else if (const QByteArray envRepo = qgetenv("MLT_REPOSITORY"); !envRepo.isEmpty()) {
        // MLT 7.x's factory init derives its default path from the executable
        // location and does NOT read $MLT_REPOSITORY when passed nullptr, so we
        // forward it explicitly (this is how the dev build finds MSYS2 plugins).
        qInfo() << "[MltEngine] Using MLT_REPOSITORY:" << envRepo;
        Mlt::Factory::init(envRepo.constData());
    } else {
        // Last resort: MLT's compiled-in default relative to the executable.
        Mlt::Factory::init(nullptr);
    }

    // Create default profile: 1080p @ 30fps progressive
    // This is a good balance for Ryzen 3 5300U editing
    m_profile = std::make_unique<Mlt::Profile>("atsc_1080p_30");

    if (!m_profile || !m_profile->is_valid()) {
        qCritical() << "[MltEngine] Failed to create MLT profile!";
        Mlt::Factory::close();
        return false;
    }

    m_initialized = true;

    qInfo() << "[MltEngine] MLT" << mltVersion().c_str() << "initialized successfully.";
    qInfo() << "[MltEngine] Profile:" << m_profile->width() << "x"
            << m_profile->height() << "@" << m_profile->fps() << "fps";

    return true;
}

void MltEngine::shutdown() {
    if (!m_initialized) return;

    qInfo() << "[MltEngine] Shutting down MLT Framework...";

    m_profile.reset();
    Mlt::Factory::close();

    m_initialized = false;
    qInfo() << "[MltEngine] Shutdown complete.";
}

Mlt::Profile& MltEngine::profile() {
    Q_ASSERT(m_initialized && "MltEngine must be initialized before accessing profile");
    return *m_profile;
}

std::string MltEngine::mltVersion() const {
    return LIBMLT_VERSION;  
}

} // namespace belugaga
