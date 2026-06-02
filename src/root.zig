const std = @import("std");
const Allocator = std.mem.Allocator;

pub const imgui = @import("imgui");

test {
    std.testing.refAllDecls(@This());
}

var allocator: ?std.mem.Allocator = null;

pub fn init(gpa: Allocator) void {
    if (getCurrentContext() == null) {
        allocator = gpa;

        _ = imgui.ImGui_CreateContext(null);
    }
}

pub fn deinit() void {
    if (getCurrentContext()) |ctx| {
        ctx.destroy();

        allocator = null;
    }
}

pub fn getCurrentContext() ?Context {
    return .getCurrent();
}

pub const Context = *opaque {
    pub fn getCurrent() ?Context {
        return @ptrCast(imgui.ImGui_GetCurrentContext());
    }

    pub fn destroy(ctx: Context) void {
        imgui.ImGui_DestroyContext(@ptrCast(ctx));
    }
};

pub const backend = struct {
    pub fn init(window: *anyopaque, wgpu_device: *anyopaque, wgpu_swap_chain_format: u32, wgpu_depth_format: u32) void {
        _ = imgui.cImGui_ImplGlfw_InitForOther(@ptrCast(window), true);

        var info: imgui.ImGui_ImplWGPU_InitInfo = .{
            .Device = @ptrCast(wgpu_device),
            .NumFramesInFlight = 1,
            .RenderTargetFormat = wgpu_swap_chain_format,
            .DepthStencilFormat = wgpu_depth_format,
            .PipelineMultisampleState = .{
                .count = 1,
                .mask = 0xffff_ffff,
            },
        };
        _ = imgui.cImGui_ImplWGPU_Init(&info);
    }

    pub fn deinit() void {
        imgui.cImGui_ImplWGPU_Shutdown();
        imgui.cImGui_ImplGlfw_Shutdown();
    }

    pub fn newFrame(framebuffer_width: f32, framebuffer_height: f32, window_width: f32, window_height: f32) void {
        imgui.cImGui_ImplWGPU_NewFrame();
        imgui.cImGui_ImplGlfw_NewFrame();

        const io = imgui.ImGui_GetIO();
        io.*.DisplaySize = .{ .x = window_width, .y = window_height };
        io.*.DisplayFramebufferScale = .{
            .x = framebuffer_width / window_width,
            .y = framebuffer_height / window_height,
        };

        imgui.ImGui_NewFrame();
    }

    pub fn draw(encoder: ?*anyopaque) void {
        imgui.ImGui_Render();
        imgui.cImGui_ImplWGPU_RenderDrawData(imgui.ImGui_GetDrawData(), @ptrCast(encoder));
    }
};
