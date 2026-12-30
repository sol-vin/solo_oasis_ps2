# R07: `space_room` — Animated Sun, 4 Nested Orbital Planets & Falling Star Emitter

require "citrine"
require "citrine/gl"
require "citrine/billboard3d"
require "citrine/particles3d"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/room_base"

module SoloOasis
  class SpaceRoomLogic
    STAR_ORIGIN_Y      =  7.88_f32
    STAR_BOX_XZ        = 12.50_f32
    STAR_BOX_Y         =  1.00_f32
    STAR_VEL_BASE_Y    = -0.25_f32
    STAR_VEL_SPREAD_XZ =  0.10_f32
    STAR_VEL_SPREAD_Y  =  0.08_f32
    STAR_GRAVITY_Y     = -0.50_f32
    STAR_SPAWN_RATE    = 15.00_f32
    STAR_LIFE_MIN_SEC  =  8.50_f32
    STAR_LIFE_MAX_SEC  = 10.50_f32
    STAR_SIZE_START    =  0.30_f32
    STAR_SIZE_END      =  0.24_f32
    STAR_PREWARM_DUR   =  9.50_f32
    STAR_PREWARM_STEP  =  0.25_f32

    SUN_CENTER_Y       = -9.72_f32
    SUN_BILLBOARD_SIZE =  3.80_f32
    SUN_ANIM_FPS       =  3.00_f32

    LAVA_PERIOD_SEC  = 20.00_f32
    TERRA_PERIOD_SEC = 40.00_f32
    TERRA_PHASE_RAD  =  1.20_f32
    GAS_PERIOD_SEC   = 60.00_f32
    GAS_PHASE_RAD    =  2.70_f32
    ICE_PERIOD_SEC   = 10.00_f32
    ICE_PHASE_RAD    =  0.80_f32

    LAVA_RADIUS        =  2.35_f32
    LAVA_Y             = -9.77_f32
    LAVA_W             =  0.76_f32
    LAVA_H             =  0.91_f32
    LAVA_TETHER_ANCHOR =  0.46_f32

    TERRA_RADIUS        =  5.13_f32
    TERRA_Y             = -9.81_f32
    TERRA_W             =  1.03_f32
    TERRA_H             =  1.15_f32
    TERRA_TETHER_ANCHOR =  0.47_f32

    GAS_RADIUS        =  9.25_f32
    GAS_Y             = -9.82_f32
    GAS_W             =  2.03_f32
    GAS_H             =  2.18_f32
    GAS_TETHER_ANCHOR =  0.48_f32

    ICE_LOCAL_RADIUS  = 1.98_f32
    ICE_W             = 0.73_f32
    ICE_H             = 0.85_f32
    ICE_TETHER_ANCHOR = 0.46_f32

    TETHER_TOP_OFFSET_Y = 16.00_f32

    @base : RoomBase
    @sun_tex : Texture
    @lava_tex : Texture
    @terra_tex : Texture
    @gas_tex : Texture
    @ice_tex : Texture
    @star_tex : Texture
    @stars : Citrine::Particles3D::ParticleEmitter3D

    def initialize(@base : RoomBase)
      @sun_tex = Texture.load(@base.asset_path("sun.cbt"))
      @lava_tex = Texture.load(@base.asset_path("lava.cbt"))
      @terra_tex = Texture.load(@base.asset_path("terra.cbt"))
      @gas_tex = Texture.load(@base.asset_path("gas.cbt"))
      @ice_tex = Texture.load(@base.asset_path("ice.cbt"))
      @star_tex = Texture.load(@base.asset_path("star.cbt"))

      @stars = Citrine::Particles3D::ParticleEmitter3D.new(
        capacity: SpaceRoomItems::STAR_PARTICLE_CAPACITY,
        origin: Vector3.new(0.0_f32, STAR_ORIGIN_Y, 0.0_f32),
        shape: Citrine::Particles3D::EmissionShape::Box,
        box_extents: Vector3.new(STAR_BOX_XZ, STAR_BOX_Y, STAR_BOX_XZ),
        velocity_base: Vector3.new(0.0_f32, STAR_VEL_BASE_Y, 0.0_f32),
        velocity_spread: Vector3.new(STAR_VEL_SPREAD_XZ, STAR_VEL_SPREAD_Y, STAR_VEL_SPREAD_XZ),
        gravity: Vector3.new(0.0_f32, STAR_GRAVITY_Y, 0.0_f32),
        spawn_rate: STAR_SPAWN_RATE,
        lifetime_min: STAR_LIFE_MIN_SEC,
        lifetime_max: STAR_LIFE_MAX_SEC,
        size_start: STAR_SIZE_START,
        size_end: STAR_SIZE_END,
        color_start: Palette::WHITE,
        color_end: Palette::SPACE_STAR_FADE_END,
        texture: @star_tex,
        additive: false,
        alpha_cutout: true,
        nearest_filter: true
      )
      @stars.prewarm(STAR_PREWARM_DUR, STAR_PREWARM_STEP)
    end

    def step(dt : Float32) : Nil
      @stars.step(dt) if dt > 0.0_f32
      nil
    end

    def draw_3d_extra : Nil
      cam = @base.fps.camera
      t = @base.room_time

      if @sun_tex.valid?
        sframe = (t * SUN_ANIM_FPS).to_i32 % SpaceRoomItems::SUN_FRAME_COUNT
        Citrine::Billboard3D.draw_frame(
          cam, @sun_tex, Vector3.new(0.0_f32, SUN_CENTER_Y, 0.0_f32),
          SUN_BILLBOARD_SIZE, SUN_BILLBOARD_SIZE,
          SpaceRoomItems::SUN_SHEET_COLS, SpaceRoomItems::SUN_SHEET_ROWS, sframe,
          mode: Citrine::Billboard3D::BillboardMode::YLocked
        )
      end

      a_lava = t * (Config::TWO_PI / LAVA_PERIOD_SEC)
      a_terra = t * (Config::TWO_PI / TERRA_PERIOD_SEC) + TERRA_PHASE_RAD
      a_gas = t * (Config::TWO_PI / GAS_PERIOD_SEC) + GAS_PHASE_RAD
      a_ice = t * (Config::TWO_PI / ICE_PERIOD_SEC) + ICE_PHASE_RAD

      x1 = Math.sin(a_lava).to_f32 * LAVA_RADIUS
      z1 = -Math.cos(a_lava).to_f32 * LAVA_RADIUS
      x2 = Math.sin(a_terra).to_f32 * TERRA_RADIUS
      z2 = -Math.cos(a_terra).to_f32 * TERRA_RADIUS
      x3 = Math.sin(a_gas).to_f32 * GAS_RADIUS
      z3 = -Math.cos(a_gas).to_f32 * GAS_RADIUS
      x4 = x3 - Math.cos(a_ice).to_f32 * ICE_LOCAL_RADIUS
      z4 = z3 + Math.sin(a_ice).to_f32 * ICE_LOCAL_RADIUS

      GL.push_matrix
      GL.load_identity
      GL.unbind_texture
      GL.blend_mode(GL::BLEND_ALPHA)
      GL.begin(GL::LINES)
      GL.color(Palette::SPACE_ORBIT_TETHER_NEAR); GL.vertex(x1, LAVA_Y + LAVA_H * LAVA_TETHER_ANCHOR, z1)
      GL.color(Palette::SPACE_ORBIT_TETHER_FAR); GL.vertex(x1, LAVA_Y + TETHER_TOP_OFFSET_Y, z1)
      GL.color(Palette::SPACE_ORBIT_TETHER_NEAR); GL.vertex(x2, TERRA_Y + TERRA_H * TERRA_TETHER_ANCHOR, z2)
      GL.color(Palette::SPACE_ORBIT_TETHER_FAR); GL.vertex(x2, TERRA_Y + TETHER_TOP_OFFSET_Y, z2)
      GL.color(Palette::SPACE_ORBIT_TETHER_NEAR); GL.vertex(x3, GAS_Y + GAS_H * GAS_TETHER_ANCHOR, z3)
      GL.color(Palette::SPACE_ORBIT_TETHER_FAR); GL.vertex(x3, GAS_Y + TETHER_TOP_OFFSET_Y, z3)
      GL.color(Palette::SPACE_ORBIT_TETHER_NEAR); GL.vertex(x4, GAS_Y + ICE_H * ICE_TETHER_ANCHOR, z4)
      GL.color(Palette::SPACE_ORBIT_TETHER_FAR); GL.vertex(x4, GAS_Y + TETHER_TOP_OFFSET_Y, z4)
      GL.end
      GL.blend_mode(GL::BLEND_NONE)
      GL.pop_matrix

      Citrine::Billboard3D.draw(cam, @lava_tex, Vector3.new(x1, LAVA_Y, z1), LAVA_W, LAVA_H, mode: Citrine::Billboard3D::BillboardMode::YLocked) if @lava_tex.valid?
      Citrine::Billboard3D.draw(cam, @terra_tex, Vector3.new(x2, TERRA_Y, z2), TERRA_W, TERRA_H, mode: Citrine::Billboard3D::BillboardMode::YLocked) if @terra_tex.valid?
      Citrine::Billboard3D.draw(cam, @gas_tex, Vector3.new(x3, GAS_Y, z3), GAS_W, GAS_H, mode: Citrine::Billboard3D::BillboardMode::YLocked) if @gas_tex.valid?
      Citrine::Billboard3D.draw(cam, @ice_tex, Vector3.new(x4, GAS_Y, z4), ICE_W, ICE_H, mode: Citrine::Billboard3D::BillboardMode::YLocked) if @ice_tex.valid?

      @stars.draw(cam)
      nil
    end

    def on_exit : Nil
      @stars.free!
    end
  end
end
