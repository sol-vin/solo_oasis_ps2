# AUTO-GENERATED COV1 ROOM OVERLAY: [R00] starting_room
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r00_starting_room_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::StartingRoomLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::STARTING_ROOM,
      "r00_starting_room",
      Vector3.new(0.04085_f32, -4.4575_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    load_room_font!(true)
    add_sprite("sp00.cbt", -2.94445_f32, -5.62113_f32, 11.80653_f32, 1.32_f32, 0.9_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, -3.14159_f32, 0.5_f32, 6.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", -0.40647_f32, -5.6758_f32, -11.7922_f32, 2.308_f32, 1.732_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, -3.14159_f32, 0.5_f32, 6.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp02.cbt", -9.12707_f32, -5.99303_f32, 0.54192_f32, 2.308_f32, 1.732_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 1.48353_f32, 0.5_f32, 6.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp03.cbt", 11.29825_f32, -6.20353_f32, -0.75319_f32, 2.308_f32, 1.732_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 1.48353_f32, 0.5_f32, 6.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_zone(SoloOasis::StartingRoomItems::ZONE_BEEF_CARD, "ov0.cbt", "", "BEEF\n\nA HEARTY SELECTION OF ROOMS", "", "", 0.5_f32, 20, 58, 288, 164, 180, 110, 280, 220, 34, 66, 260, 148, 18, TextAlign::Center, true)
    add_zone(SoloOasis::StartingRoomItems::ZONE_CHICKEN_CARD, "ov0.cbt", "", "CHICKEN\n\nNOURISHING SOUPS \nWITH ADDED FLAVOR", "", "", 0.5_f32, 20, 58, 288, 164, 180, 110, 280, 220, 34, 66, 260, 148, 18, TextAlign::Center, true)
    add_zone(SoloOasis::StartingRoomItems::ZONE_VEGGIE_CARD, "ov0.cbt", "", "VEGGIE\n\nORIGINAL NOSTALIGIC FLAVOR", "", "", 0.5_f32, 20, 58, 288, 164, 180, 110, 280, 220, 34, 66, 260, 148, 18, TextAlign::Center, true)
    add_zone(SoloOasis::StartingRoomItems::ZONE_MUSHROOM_CARD, "ov0.cbt", "", "POISONOUS MUSHROOM\n\nTHE LAST SOUP YOU'LL EVER EAT!", "", "", 0.5_f32, 20, 58, 288, 164, 180, 110, 280, 220, 34, 66, 260, 148, 18, TextAlign::Center, true)
    @logic = SoloOasis::StartingRoomLogic.new(self)
    start_music!
    debug_puts "[ROOM] MOUNTED R00 starting_room"
  end

  def update_room(dt : Float32) : Nil
    if lg = @logic
      lg.step(dt)
    end
    nil
  end

  def draw_2d_before_hud : Nil
    if lg = @logic
      lg.draw_2d_extra
    end
    nil
  end

  def on_exit : Nil
    if lg = @logic
      lg.on_exit
    end
    @logic = nil
    debug_puts "[ROOM] UNLOADED R00 starting_room"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
