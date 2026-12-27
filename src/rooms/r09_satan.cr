# AUTO-GENERATED COV1 ROOM OVERLAY: [R09] satan
# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition.

require "citrine"
require "../shared/ipc"
require "../shared/room_base"

module RoomOverlayHost
  @@base : SoloOasis::RoomBase? = nil

  def self.init(ipc_addr : UInt32) : Int32
    spawn = Vector3.new(8.125_f32, -9.5_f32, 0.0_f32)
    b = SoloOasis::RoomBase.new(
      9,
      "r09_satan",
      ipc_addr,
      spawn,
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    b.add_sprite("sp00.cbt", 0.0_f32, -10.84557_f32, 0.0_f32, 3.0_f32, 2.0_f32, 2, 0.0_f32, 0.5_f32, 6.0_f32, 255)
    b.add_sprite("sp01.cbt", 1.49965_f32, -12.25245_f32, 0.04041_f32, 0.215_f32, 0.585_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", -1.20433_f32, -12.25896_f32, 0.0445_f32, 0.215_f32, 0.585_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", -0.16934_f32, -12.25896_f32, 1.51802_f32, 0.215_f32, 0.585_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", -0.45883_f32, -12.25896_f32, -1.34602_f32, 0.215_f32, 0.585_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", 1.33169_f32, -12.2547_f32, 0.85829_f32, 0.215_f32, 0.585_f32, 2, -0.74646_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", -0.0413_f32, -12.25896_f32, -1.46642_f32, 0.215_f32, 0.585_f32, 2, -0.74646_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", -0.80882_f32, -12.25896_f32, 1.15199_f32, 0.215_f32, 0.585_f32, 2, -0.74646_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", 1.17355_f32, -12.25896_f32, -0.9827_f32, 0.215_f32, 0.585_f32, 2, -0.74646_f32, 0.0_f32, 0.0_f32, 255)
    b.start_music!
    @@base = b
    debug_puts "[ROOM] MOUNTED R09 satan"
    1
  end

  def self.step : Int32
    if b = @@base
      dt = b.step_common
    end
    1
  end

  def self.draw : Int32
    if b = @@base
      Citrine.clear_background(b.clear_color)
      Citrine.begin_mode_3d(b.fps.camera)
      b.draw_3d_world_and_sprites
      Citrine.end_mode_3d
      b.draw_2d_overlays_and_hud(false)
    end
    1
  end

  def self.shutdown : Int32
    if b = @@base
      b.shutdown!
    end
    @@base = nil
    debug_puts "[ROOM] UNLOADED R09 satan"
    1
  end
end

def __ovl_init(ipc_addr : UInt32) : Int32
  RoomOverlayHost.init(ipc_addr)
end

def __ovl_step : Int32
  RoomOverlayHost.step
end

def __ovl_draw : Int32
  RoomOverlayHost.draw
end

def __ovl_shutdown : Int32
  RoomOverlayHost.shutdown
end
