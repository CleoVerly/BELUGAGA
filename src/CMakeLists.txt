# ─── Source Subdirectory ────────────────────────────────────
add_subdirectory(engine)
add_subdirectory(ui)

# ─── Main Executable ───────────────────────────────────────
qt_add_executable(Belugaga
    main.cpp
)

target_link_libraries(Belugaga PRIVATE
    BelugagaEngine
    BelugagaUI
    BelugagaUIplugin
    Qt6::Core
    Qt6::Gui
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Widgets
)

# Windows: hide console in release
set_target_properties(Belugaga PROPERTIES
    WIN32_EXECUTABLE $<CONFIG:Release>
)
