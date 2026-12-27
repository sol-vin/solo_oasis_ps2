# AUTO-GENERATED COV1 ROOM OVERLAY: [R30] the_press_conference
# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition.

require "citrine"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/veggie_and_finale"

module RoomOverlayHost
  @@base : SoloOasis::RoomBase? = nil
  @@logic : SoloOasis::PressConferenceLogic? = nil

  def self.init(ipc_addr : UInt32) : Int32
    spawn = Vector3.new(5.7525_f32, -2.0_f32, 0.0_f32)
    b = SoloOasis::RoomBase.new(
      30,
      "r30_the_press_conference",
      ipc_addr,
      spawn,
      -1.5708_f32,
      -1,
      true,
      "timeline.cas",
      false
    )
    b.add_sprite("sp00.cbt", -6.71098_f32, -4.31653_f32, 3.0e-5_f32, 1.94_f32, 2.47_f32, 0, 1.5708_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", -0.57897_f32, -3.5917_f32, 4.44841_f32, 4.8_f32, 2.95_f32, 0, -0.61544_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", -0.57897_f32, -3.5917_f32, -3.76784_f32, 4.8_f32, 2.95_f32, 0, 0.6161_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp02.cbt", -2.16967_f32, -4.49305_f32, 2.25572_f32, 0.64_f32, 1.045_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp02.cbt", -2.16967_f32, -4.49305_f32, 1.02028_f32, 0.64_f32, 1.045_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp02.cbt", -2.16967_f32, -4.49305_f32, -0.32686_f32, 0.64_f32, 1.045_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp02.cbt", -2.16967_f32, -4.49305_f32, -1.47853_f32, 0.64_f32, 1.045_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp02.cbt", 1.66697_f32, -4.49305_f32, -5.569_f32, 0.64_f32, 1.045_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp02.cbt", 2.47259_f32, -4.49305_f32, -6.38255_f32, 0.64_f32, 1.045_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp02.cbt", 2.83513_f32, -4.49305_f32, -7.31619_f32, 0.64_f32, 1.045_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp02.cbt", 1.16874_f32, -4.49305_f32, 6.30599_f32, 0.64_f32, 1.045_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp02.cbt", 3.11312_f32, -4.49305_f32, 7.9508_f32, 0.64_f32, 1.045_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp02.cbt", 2.3182_f32, -4.49305_f32, 6.75462_f32, 0.64_f32, 1.045_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    lg = SoloOasis::PressConferenceLogic.new(b, 2.49_f32, 3.87_f32)
    @@logic = lg
    b.start_music!
    @@base = b
    debug_puts "[ROOM] MOUNTED R30 the_press_conference"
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
      if lg = @@logic
        lg.draw_3d_extra
      end
      Citrine.end_mode_3d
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
    debug_puts "[ROOM] UNLOADED R30 the_press_conference"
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
