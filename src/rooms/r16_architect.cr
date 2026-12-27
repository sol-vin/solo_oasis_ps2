# AUTO-GENERATED COV1 ROOM OVERLAY: [R16] architect
# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition.

require "citrine"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/chicken_track"

module RoomOverlayHost
  @@base : SoloOasis::RoomBase? = nil
  @@logic : SoloOasis::HandVoiceRoomLogic? = nil

  def self.init(ipc_addr : UInt32) : Int32
    spawn = Vector3.new(3.25_f32, 0.2_f32, 0.0_f32)
    b = SoloOasis::RoomBase.new(
      16,
      "r16_architect",
      ipc_addr,
      spawn,
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    b.add_sprite("sp00.cbt", 0.0_f32, -1.4964_f32, 0.0_f32, 2.27_f32, 2.57_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    lg = SoloOasis::HandVoiceRoomLogic.new(b, 8, 3.0_f32)
    lg.set_vo_duration(0, 5.7571_f32)
    lg.set_vo_duration(1, 5.25442_f32)
    lg.set_vo_duration(2, 3.59429_f32)
    lg.set_vo_duration(3, 4.64662_f32)
    lg.set_vo_duration(4, 3.03175_f32)
    lg.set_vo_duration(5, 2.61723_f32)
    lg.set_vo_duration(6, 4.39655_f32)
    lg.set_vo_duration(7, 12.22014_f32)
    @@logic = lg
    b.start_music!
    @@base = b
    debug_puts "[ROOM] MOUNTED R16 architect"
    1
  end

  def self.step : Int32
    if b = @@base
      dt = b.step_common
      if lg = @@logic
        lg.step(dt)
      end
    end
    1
  end

  def self.draw : Int32
    if b = @@base
      Citrine.clear_background(b.clear_color)
      Citrine.begin_mode_3d(b.fps.camera)
      b.draw_3d_world_and_sprites
      Citrine.end_mode_3d
      if lg = @@logic
        lg.draw_2d_extra
      end
      b.draw_2d_overlays_and_hud(false)
    end
    1
  end

  def self.shutdown : Int32
    if lg = @@logic
      lg.free!
    end
    @@logic = nil
    if b = @@base
      b.shutdown!
    end
    @@base = nil
    debug_puts "[ROOM] UNLOADED R16 architect"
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
