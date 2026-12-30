# R00: `starting_room` — Apartment Hub, Track Completion Rings & 4 Soup Portals
# Uses `RoomItemRegistry` (`StartingRoomItems::*` -> `Rooms::*`) and `FPSController3D#on_trigger_stay`
# so zero raw numeric trigger IDs (`101..104`, `14`, `3`) appear in hub logic.

require "citrine"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"

module SoloOasis
  class StartingRoomLogic
    RING_SEGMENTS           =      24
    RING_SHADOW_ALPHA_SCALE =     165
    RING_SHADOW_OUTER_PAD   = 1.1_f32
    RING_SHADOW_STROKE_PAD  = 0.8_f32
    RING_MIN_INNER_RADIUS   = 1.0_f32
    RING_MIN_SHADOW_INNER   = 0.5_f32

    TRACK_BADGE_CY        = 422.0_f32
    TRACK_BADGE_RADIUS    =   7.0_f32
    TRACK_BADGE_THICKNESS =   2.2_f32
    TRACK_BEEF_CX         =  26.0_f32
    TRACK_VEGGIE_CX       =  48.0_f32
    TRACK_CHICKEN_CX      =  70.0_f32
    TRACK_MUSHROOM_CX     =  92.0_f32

    MUSHROOM_PULSE_SPEED     =   5.2_f32
    MUSHROOM_PULSE_HALF      =   0.5_f32
    MUSHROOM_HALO_ALPHA_BASE =  60.0_f32
    MUSHROOM_HALO_ALPHA_SPAN = 100.0_f32
    MUSHROOM_RING_ALPHA_BASE = 165.0_f32
    MUSHROOM_RING_ALPHA_SPAN =  90.0_f32
    MUSHROOM_RADIUS_BASE     =   6.5_f32
    MUSHROOM_RADIUS_SPAN     =   1.6_f32
    MUSHROOM_HALO_WIDTH      =   1.8_f32
    MUSHROOM_RING_THICKNESS  =   2.3_f32

    @base : RoomBase
    @armed : Bool

    def initialize(@base : RoomBase)
      @base.exit_enabled = false
      @armed = false

      unlocked = @base.state.mushroom_unlocked?
      @base.register_portal(StartingRoomItems::PORTAL_BEEF_SOUP, Rooms::FIRST_BEEF, "portal_beef_soup")
      @base.register_portal(StartingRoomItems::PORTAL_CHICKEN_SOUP, Rooms::FIRST_CHICKEN, "portal_chicken_soup")
      @base.register_portal(StartingRoomItems::PORTAL_VEGGIE_SOUP, Rooms::FIRST_VEGGIE, "portal_veggie_soup")
      @base.register_portal(StartingRoomItems::PORTAL_MUSHROOM_SOUP, Rooms::FIRST_MUSHROOM, "portal_mushroom_soup", enabled: unlocked)

      sync_mushroom_visibility!

      @base.fps.on_trigger_stay do |_ctrl, uid, _ci, _dt|
        if @armed && @base.state.next_room < 0
          target_room = @base.registry.portal_target_for(uid)
          if target_room >= Rooms::STARTING_ROOM
            @base.request_transition(target_room)
          end
        end
      end
    end

    private def sync_mushroom_visibility! : Nil
      unlocked = @base.state.mushroom_unlocked?
      @base.set_sprite_visible(StartingRoomItems::SPRITE_MUSHROOM_BOWL, unlocked)
      @base.set_zone_enabled(StartingRoomItems::ZONE_MUSHROOM_CARD, unlocked)
      @base.registry.set_enabled(StartingRoomItems::PORTAL_MUSHROOM_SOUP, unlocked)
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      sync_mushroom_visibility!

      if !@armed && @base.room_time >= StartingRoomItems::PORTAL_ARM_DELAY_SEC
        @armed = true
        try_enter_overlapping_portal!
      end
      nil
    end

    private def try_enter_overlapping_portal! : Nil
      return if @base.state.next_room >= 0
      items = @base.registry.items
      i = 0
      while i < items.size
        it = items[i]
        if it.kind == RoomItemKind::Portal && it.enabled && @base.fps.trigger_active?(it.id)
          @base.request_transition(it.value)
          return
        end
        i += 1
      end
      nil
    end

    private def draw_ring_2d(cx : Float32, cy : Float32, r_in : Float32, r_out : Float32, col : Color) : Nil
      step_rad = Config::TWO_PI / RING_SEGMENTS.to_f32
      prev_c = 1.0_f32
      prev_s = 0.0_f32
      i = 1
      while i <= RING_SEGMENTS
        ang = i == RING_SEGMENTS ? 0.0_f32 : (i.to_f32 * step_rad)
        cur_c = Math.cos(ang).to_f32
        cur_s = Math.sin(ang).to_f32
        Citrine.draw_quad(
          cx + prev_c * r_in, cy + prev_s * r_in,
          cx + prev_c * r_out, cy + prev_s * r_out,
          cx + cur_c * r_out, cy + cur_s * r_out,
          cx + cur_c * r_in, cy + cur_s * r_in,
          col
        )
        prev_c = cur_c
        prev_s = cur_s
        i += 1
      end
      nil
    end

    private def draw_track_circle(cx : Float32, cy : Float32, radius : Float32, thickness : Float32, col : Color, completed : Bool) : Nil
      sh_a = ((col.a.to_i32 * RING_SHADOW_ALPHA_SCALE) // Config::MAX_ALPHA_U8_I32).clamp(0, Config::MAX_ALPHA_U8_I32).to_u8
      shadow = Palette.with_alpha(Palette::HUB_RING_SHADOW, sh_a)
      if completed
        Citrine.draw_circle(cx, cy, radius + RING_SHADOW_OUTER_PAD, shadow)
        Citrine.draw_circle(cx, cy, radius, col)
      else
        r_in = radius - thickness
        r_in = RING_MIN_INNER_RADIUS if r_in < RING_MIN_INNER_RADIUS
        sh_in = (r_in - RING_SHADOW_STROKE_PAD) > RING_MIN_SHADOW_INNER ? (r_in - RING_SHADOW_STROKE_PAD) : RING_MIN_SHADOW_INNER
        draw_ring_2d(cx, cy, sh_in, radius + RING_SHADOW_STROKE_PAD, shadow)
        draw_ring_2d(cx, cy, r_in, radius, col)
      end
      nil
    end

    def draw_2d_extra : Nil
      st = @base.state
      draw_track_circle(TRACK_BEEF_CX, TRACK_BADGE_CY, TRACK_BADGE_RADIUS, TRACK_BADGE_THICKNESS, Palette::HUB_RING_BEEF, st.has_beef)
      draw_track_circle(TRACK_VEGGIE_CX, TRACK_BADGE_CY, TRACK_BADGE_RADIUS, TRACK_BADGE_THICKNESS, Palette::HUB_RING_VEGGIE, st.has_veggie)
      draw_track_circle(TRACK_CHICKEN_CX, TRACK_BADGE_CY, TRACK_BADGE_RADIUS, TRACK_BADGE_THICKNESS, Palette::HUB_RING_CHICKEN, st.has_chicken)

      if st.mushroom_unlocked?
        if st.has_mushroom
          draw_track_circle(TRACK_MUSHROOM_CX, TRACK_BADGE_CY, TRACK_BADGE_RADIUS, TRACK_BADGE_THICKNESS, Palette::HUB_RING_MUSHROOM, true)
        else
          pulse = (Math.sin(@base.room_time * MUSHROOM_PULSE_SPEED).to_f32 + 1.0_f32) * MUSHROOM_PULSE_HALF
          halo_a = (MUSHROOM_HALO_ALPHA_BASE + pulse * MUSHROOM_HALO_ALPHA_SPAN).clamp(0.0_f32, Config::MAX_ALPHA_F32).to_u8
          ring_a = (MUSHROOM_RING_ALPHA_BASE + pulse * MUSHROOM_RING_ALPHA_SPAN).clamp(0.0_f32, Config::MAX_ALPHA_F32).to_u8
          p_rad = MUSHROOM_RADIUS_BASE + pulse * MUSHROOM_RADIUS_SPAN
          draw_ring_2d(TRACK_MUSHROOM_CX, TRACK_BADGE_CY, p_rad, p_rad + MUSHROOM_HALO_WIDTH, Palette.with_alpha(Palette::HUB_PULSE_HALO, halo_a))
          draw_track_circle(TRACK_MUSHROOM_CX, TRACK_BADGE_CY, p_rad, MUSHROOM_RING_THICKNESS, Palette.with_alpha(Palette::HUB_PULSE_RING, ring_a), false)
        end
      end
      nil
    end

    def on_exit : Nil
    end
  end
end
