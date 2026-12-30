# R31: `credits` — 3m x 3m White-Bordered Stage & 4 Surrounding 3D Credit Walls

require "citrine"
require "citrine/audio"
require "citrine/billboard3d"
require "../shared/constants"
require "../shared/room_registry"
require "../shared/room_base"

module SoloOasis
  class CreditsLogic
    INITIAL_SCROLL_Y       = -14.25_f32
    SCROLL_STOP_STREAM_SEC = 171.50_f32
    SCROLL_SPEED_MPS       =   0.19_f32
    SKIP_UNLOCK_SEC        =   6.00_f32

    PANEL_VISIBLE_MAX_Y =   2.50_f32
    PANEL_VISIBLE_MIN_Y = -24.50_f32
    PANEL_SIZE          =   8.40_f32
    PANEL_2_OFFSET_Y    =  16.80_f32
    PANEL_3_OFFSET_Y    =  25.20_f32

    WALL_EAST_X   =  3.28_f32
    WALL_WEST_X   = -3.16_f32
    WALL_CENTER_X =  0.06_f32
    WALL_NORTH_Z  = -3.22_f32
    WALL_SOUTH_Z  =  3.22_f32

    @base : RoomBase
    @cred0 : Texture
    @cred1 : Texture
    @cred2 : Texture
    @cred3 : Texture
    @scroll_y : Float32
    @stopped : Bool

    def initialize(@base : RoomBase)
      @base.exit_enabled = false
      @cred0 = Texture.load(@base.asset_path("cred0.cbt"))
      @cred1 = Texture.load(@base.asset_path("cred1.cbt"))
      @cred2 = Texture.load(@base.asset_path("cred2.cbt"))
      @cred3 = Texture.load(@base.asset_path("cred3.cbt"))
      @scroll_y = INITIAL_SCROLL_Y
      @stopped = false
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      if Audio.stream_elapsed_seconds >= SCROLL_STOP_STREAM_SEC
        @stopped = true
      end
      @scroll_y += dt * SCROLL_SPEED_MPS unless @stopped

      if @base.room_time >= SKIP_UNLOCK_SEC && @base.interact_pressed? &&
         @base.state.next_room < 0
        @base.request_transition(Rooms::STARTING_ROOM)
      end
      nil
    end

    private def draw_panel_4walls(cam : Camera3D, tex : Texture, y : Float32) : Nil
      return unless tex.valid?
      return if y > PANEL_VISIBLE_MAX_Y || y < PANEL_VISIBLE_MIN_Y
      Citrine::Billboard3D.draw(cam, tex, Vector3.new(WALL_EAST_X, y, 0.0_f32), PANEL_SIZE, PANEL_SIZE, mode: Citrine::Billboard3D::BillboardMode::FixedWall, wall_yaw: -Config::HALF_PI)
      Citrine::Billboard3D.draw(cam, tex, Vector3.new(WALL_WEST_X, y, 0.0_f32), PANEL_SIZE, PANEL_SIZE, mode: Citrine::Billboard3D::BillboardMode::FixedWall, wall_yaw: Config::HALF_PI)
      Citrine::Billboard3D.draw(cam, tex, Vector3.new(WALL_CENTER_X, y, WALL_NORTH_Z), PANEL_SIZE, PANEL_SIZE, mode: Citrine::Billboard3D::BillboardMode::FixedWall, wall_yaw: 0.0_f32)
      Citrine::Billboard3D.draw(cam, tex, Vector3.new(WALL_CENTER_X, y, WALL_SOUTH_Z), PANEL_SIZE, PANEL_SIZE, mode: Citrine::Billboard3D::BillboardMode::FixedWall, wall_yaw: Config::PI_F32)
      nil
    end

    def draw_3d_extra : Nil
      cam = @base.fps.camera
      draw_panel_4walls(cam, @cred0, @scroll_y)
      draw_panel_4walls(cam, @cred1, @scroll_y - PANEL_SIZE)
      draw_panel_4walls(cam, @cred2, @scroll_y - PANEL_2_OFFSET_Y)
      draw_panel_4walls(cam, @cred3, @scroll_y - PANEL_3_OFFSET_Y)
      nil
    end

    def draw_2d_extra : Nil
      nil
    end

    def on_exit : Nil
    end
  end
end
