const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const imgui_dep = b.dependency("imgui", .{});
    const dcimgui_dep = b.dependency("dcimgui", .{});
    const glfw_dep = b.dependency("glfw", .{});
    const dawn_dep = b.dependency("dawn", .{});

    const translate_c = b.addTranslateC(.{
        .root_source_file = b.path("include/imgui.h"),
        .target = target,
        .optimize = optimize,
    });
    translate_c.addIncludePath(dcimgui_dep.path(""));
    translate_c.addIncludePath(imgui_dep.path(""));
    translate_c.addIncludePath(dawn_dep.path("include"));

    const lib = b.addLibrary(.{
        .name = "imgui",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libcpp = true,
        }),
    });
    lib.root_module.addCSourceFiles(.{
        .root = dcimgui_dep.path(""),
        .files = &.{
            "dcimgui.cpp",
            "backends/dcimgui_impl_glfw.cpp",
            "backends/dcimgui_impl_wgpu.cpp",
        },
    });
    lib.root_module.addCSourceFiles(.{
        .root = imgui_dep.path(""),
        .files = &.{
            "imgui_demo.cpp",
            "imgui_draw.cpp",
            "imgui_tables.cpp",
            "imgui_widgets.cpp",
            "imgui.cpp",
            "backends/imgui_impl_glfw.cpp",
            "backends/imgui_impl_wgpu.cpp",
        },
        .flags = &.{"-DIMGUI_IMPL_WEBGPU_BACKEND_DAWN"},
        .language = .objective_cpp,
    });
    lib.root_module.addIncludePath(dcimgui_dep.path(""));
    lib.root_module.addIncludePath(dcimgui_dep.path("backends"));
    lib.root_module.addIncludePath(imgui_dep.path(""));
    lib.root_module.addIncludePath(imgui_dep.path("backends"));
    lib.root_module.addIncludePath(glfw_dep.path("include"));
    lib.root_module.addIncludePath(dawn_dep.path("include"));

    b.installArtifact(lib);

    const mod = b.addModule("root", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .imports = &.{
            .{ .name = "imgui", .module = translate_c.createModule() },
        },
    });

    const mod_tests = b.addTest(.{
        .root_module = mod,
    });
    mod_tests.root_module.linkLibrary(lib);

    const run_mod_tests = b.addRunArtifact(mod_tests);

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_mod_tests.step);
}
