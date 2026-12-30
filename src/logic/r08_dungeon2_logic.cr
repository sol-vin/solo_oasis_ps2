# R08: `dungeon2` — 85 Clickable Treasures & Rainbow Wave `$2,874,527` Jackpot Counter

require "citrine"
require "citrine/gl"
require "citrine/audio"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/room_base"

module SoloOasis
  struct TreasureItem
    property uid : Int32
    property tex : Texture
    property has_tex : Bool
    property pos : Vector3
    property w : Float32
    property h : Float32
    property value : Int32
    property collected : Bool

    def initialize(
      @uid : Int32,
      @tex : Texture,
      @has_tex : Bool,
      @pos : Vector3,
      @w : Float32,
      @h : Float32,
      @value : Int32,
    )
      @collected = false
    end
  end

  class Dungeon2Logic
    TREASURE_INTERACT_RADIUS =   0.25_f32
    ALPHA_CUTOUT_REF         =         24
    BOB_SPEED_RAD            =   2.80_f32
    BOB_PHASE_STEP           =   0.45_f32
    BOB_AMP_Y                =   0.07_f32
    HALF_EXTENT_SCALE        =   0.50_f32
    MIN_NORM_DIST            = 0.0001_f32

    ONE_MILLION        = 1_000_000
    ONE_THOUSAND       =     1_000
    PAD_TWO_ZERO_LIMIT =        10
    PAD_ONE_ZERO_LIMIT =       100

    COUNTER_Y         = 22
    COUNTER_FONT_SIZE = 20

    @base : RoomBase
    @coins : Citrine::Audio::SoundGroup
    @items : Array(TreasureItem)
    @batch_texs : Array(Texture)
    @money : Int32

    def initialize(@base : RoomBase)
      @base.fps.interact_radius = TREASURE_INTERACT_RADIUS
      @coins = Citrine::Audio::SoundGroup.new(Audio::Bus::SFX)
      Dungeon2Items::COIN_SFX_COUNT.times { |i| @coins.add(@base.asset_path("coin#{i}.vag")) }
      @items = [] of TreasureItem
      @batch_texs = [] of Texture
      @money = 0

      @base.fps.on_primary_interact do |_ctrl, hit|
        try_collect_treasure!(hit.user_id, hit.collider_index)
      end
    end

    def add_item(uid : Int32, tex_rel : String, x : Float32, y : Float32, z : Float32, w : Float32, h : Float32, value : Int32) : Nil
      @base.register_collectible(uid, "treasure", value)
      tex = tex_rel != "" ? @base.load_cached_texture(tex_rel) : Texture.new(0_u32, 0, 0)
      if tex.handle > 0_u32
        seen = false
        ti = 0
        while ti < @batch_texs.size
          if @batch_texs[ti].handle == tex.handle
            seen = true
            break
          end
          ti += 1
        end
        @batch_texs << tex unless seen
      end
      @items << TreasureItem.new(uid, tex, tex.handle > 0_u32, Vector3.new(x, y, z), w, h, value)
      nil
    end

    private def try_collect_treasure!(uid : Int32, collider_idx : Int32) : Nil
      return unless @base.registry.interactable?(uid)
      gained = @base.registry.mark_collected!(uid)
      return if gained <= 0

      i = 0
      while i < @items.size
        if @items[i].uid == uid && !@items[i].collected
          @items[i].collected = true
          break
        end
        i += 1
      end

      @money += gained
      @base.world.set_collider_enabled(collider_idx, false) if collider_idx >= 0
      @coins.play_next
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      f_uid = @base.fps.focused_user_id
      if @base.registry.interactable?(f_uid) && @base.interact_pressed?
        try_collect_treasure!(f_uid, @base.fps.focused_collider_index)
      end
      nil
    end

    def draw_3d_extra : Nil
      return if @batch_texs.empty?
      cam = @base.fps.camera
      cx = cam.position.x
      cz = cam.position.z
      t = @base.room_time

      GL.push_matrix
      GL.load_identity
      GL.cull_face(GL::CULL_NONE)
      GL.tex_filter(false)
      GL.tex_wrap(true)
      GL.blend_mode(GL::BLEND_NONE)
      GL.depth_mask(true)
      GL.alpha_test(true, ALPHA_CUTOUT_REF)

      ti = 0
      while ti < @batch_texs.size
        btex = @batch_texs[ti]
        th = btex.handle
        GL.bind_texture(btex)
        GL.begin(GL::QUADS)
        GL.color(Palette::WHITE)

        i = 0
        while i < @items.size
          it = @items[i]
          if !it.collected && it.tex.handle == th
            px = it.pos.x
            py = it.pos.y + (Math.sin(t * BOB_SPEED_RAD + i.to_f32 * BOB_PHASE_STEP).to_f32 + 1.0_f32) * BOB_AMP_Y
            pz = it.pos.z
            dx = cx - px
            dz = cz - pz
            dlen = Math.sqrt(dx * dx + dz * dz).to_f32
            hw = it.w * HALF_EXTENT_SCALE
            hh = it.h * HALF_EXTENT_SCALE
            rx = dlen > MIN_NORM_DIST ? ((dz / dlen) * hw) : hw
            rz = dlen > MIN_NORM_DIST ? ((-dx / dlen) * hw) : 0.0_f32

            GL.tex_coord(0.0_f32, 0.0_f32); GL.vertex(px - rx, py + hh, pz - rz)
            GL.tex_coord(0.0_f32, 1.0_f32); GL.vertex(px - rx, py - hh, pz - rz)
            GL.tex_coord(1.0_f32, 1.0_f32); GL.vertex(px + rx, py - hh, pz + rz)
            GL.tex_coord(1.0_f32, 0.0_f32); GL.vertex(px + rx, py + hh, pz + rz)
          end
          i += 1
        end

        GL.end
        ti += 1
      end

      GL.alpha_test(false)
      GL.tex_wrap(false)
      GL.tex_filter(true)
      GL.unbind_texture
      GL.pop_matrix
      nil
    end

    private def format_dollars(v : Int32) : String
      if v >= ONE_MILLION
        m = v // ONE_MILLION
        rem = v % ONE_MILLION
        k = rem // ONE_THOUSAND
        u = rem % ONE_THOUSAND
        ks = k < PAD_TWO_ZERO_LIMIT ? "00#{k}" : (k < PAD_ONE_ZERO_LIMIT ? "0#{k}" : "#{k}")
        us = u < PAD_TWO_ZERO_LIMIT ? "00#{u}" : (u < PAD_ONE_ZERO_LIMIT ? "0#{u}" : "#{u}")
        "$#{m},#{ks},#{us}"
      elsif v >= ONE_THOUSAND
        k = v // ONE_THOUSAND
        u = v % ONE_THOUSAND
        us = u < PAD_TWO_ZERO_LIMIT ? "00#{u}" : (u < PAD_ONE_ZERO_LIMIT ? "0#{u}" : "#{u}")
        "$#{k},#{us}"
      else
        "$#{v}"
      end
    end

    def draw_2d_extra : Nil
      s = format_dollars(@money)
      fnt = @base.room_font
      if @money >= Dungeon2Items::JACKPOT_TOTAL_DOLLARS
        fnt.draw_rainbow(s, Config::SCREEN_CENTER_X, COUNTER_Y, COUNTER_FONT_SIZE, @base.room_time, Config::MAX_ALPHA_U8_I32.to_u8, align: TextAlign::Center)
      else
        fnt.draw_centered(s, Config::SCREEN_CENTER_X, COUNTER_Y, COUNTER_FONT_SIZE, Palette::DUNGEON2_MONEY_GOLD, true)
      end
      nil
    end

    def on_exit : Nil
    end
  end
end
