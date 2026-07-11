// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// main.cpp — Belugaga Video Editor Entry Point
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

#include "engine/MltEngine.h"
#include "engine/VideoPlayer.h"
#include "engine/MediaModel.h"

#include <QApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QIcon>
#include <QDebug>

int main(int argc, char* argv[]) {
    // ─── Application Setup ────────────────────────────────
    QApplication app(argc, argv);
    app.setApplicationName("Belugaga");
    app.setApplicationVersion("0.1.0");
    app.setOrganizationName("Belugaga");
    app.setOrganizationDomain("belugaga.dev");

    // Use the universal style for a clean cross-platform look
    QQuickStyle::setStyle("Basic");

    qInfo() << "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━";
    qInfo() << "  BELUGAGA Video Editor v0.1.0";
    qInfo() << "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━";

    // ─── Initialize MLT Engine ────────────────────────────
    auto& mltEngine = belugaga::MltEngine::instance();
    if (!mltEngine.initialize()) {
        qCritical() << "FATAL: Failed to initialize MLT engine.";
        return 1;
    }

    // ─── Create VideoPlayer + Media bin ───────────────────
    belugaga::VideoPlayer videoPlayer;
    belugaga::MediaModel mediaLibrary;

    // ─── QML Engine Setup ─────────────────────────────────
    QQmlApplicationEngine engine;

    // The BelugagaUI module is built with RESOURCE_PREFIX "/", so its qmldir
    // lives at ":/Belugaga/UI". Add the resource root to the import path so
    // the module (and its Main type) can be resolved via loadFromModule().
    engine.addImportPath(QStringLiteral(":/"));

    // Expose C++ objects to QML
    engine.rootContext()->setContextProperty("videoPlayer", &videoPlayer);
    engine.rootContext()->setContextProperty("mediaLibrary", &mediaLibrary);

    // Load the main QML file

    QObject::connect(
        &engine, &QQmlApplicationEngine::objectCreationFailed,
        &app, []() {
            qCritical() << "FATAL: Failed to create QML root object.";
            QCoreApplication::exit(1);
        },
        Qt::QueuedConnection
    );

    // Load the root component via its QML module (not a raw file URL).
    // Loading by file URL adds an implicit local-directory import that
    // re-registers sibling .qml files as plain components, shadowing the
    // BelugagaTheme singleton ("...was a singleton at compile time..." error).
    engine.loadFromModule("Belugaga.UI", "Main");

    if (engine.rootObjects().isEmpty()) {
        qCritical() << "FATAL: No QML root objects created.";
        return 1;
    }

    qInfo() << "[Main] Application started successfully.";

    // ─── Run Event Loop ───────────────────────────────────
    const int result = app.exec();

    // ─── Cleanup ──────────────────────────────────────────
    qInfo() << "[Main] Shutting down...";
    mltEngine.shutdown();

    return result;
}
