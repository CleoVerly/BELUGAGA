# ─── UI Library ─────────────────────────────────────────────
qt_add_library(BelugagaUI STATIC)

set_source_files_properties(qml/BelugagaTheme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(BelugagaUI
    URI Belugaga.UI
    VERSION 1.0
    RESOURCE_PREFIX "/"
    QML_FILES
        qml/Main.qml
        qml/VideoMonitor.qml
        qml/ControlBar.qml
        qml/StatusBar.qml
        qml/TimelinePanel.qml
        qml/MediaPool.qml
        qml/BelugagaTheme.qml
)

target_include_directories(BelugagaUI PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}
)

target_link_libraries(BelugagaUI PUBLIC
    Qt6::Core
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Multimedia
)
