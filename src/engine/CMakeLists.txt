# ─── Engine Library ─────────────────────────────────────────
add_library(BelugagaEngine STATIC
    MltEngine.cpp
    MltEngine.h
    MediaModel.cpp
    MediaModel.h
    Timeline.cpp
    Timeline.h
    TimelineModel.cpp
    TimelineModel.h
    VideoPlayer.cpp
    VideoPlayer.h
    FrameBridge.cpp
    FrameBridge.h
)

target_include_directories(BelugagaEngine PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}
)

target_link_libraries(BelugagaEngine PUBLIC
    Qt6::Core
    Qt6::Gui
    Qt6::Multimedia
    PkgConfig::MLT
    PkgConfig::MLTXX
)
