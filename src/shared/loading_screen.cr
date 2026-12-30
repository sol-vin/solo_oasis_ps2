# Diegetic Double-Buffered PlayStation 2 Boot & Loading Screen Subsystem
#
# - Initial Boot -> `R00 (starting_room)`:
#   Displays ONLY the centered SoupJam 2026 boot logo (`boot.cbt`) on a warm cream canvas
#   with zero text while `starting_room` loads in behind it.
# - Room-to-Room Transitions across all 32 rooms:
#   Fill-fits the `starting_room` sunlit sky & clouds texture (`l_sky.cbt`) across 640x448,
#   paired with a clean diegetic loading bar carrying ONLY the active soup track logo
#   (`Beef`, `Chicken`, `Veggie`, or `Mushroom` from `l_soups.cbt` `SpriteSheet`) — or the
#   `SoupJam 2026` logo (`boot.cbt`) when loading back into `starting_room`.

require "citrine"
require "citrine/math"
require "../generated/rooms_meta"
require "./constants"
require "./palette"
require "./room_registry"
require "./ipc"

module SoloOasis
  class LoadingScreen
    def self.track_fill_color(track : Int32) : Color
      case track
      when Tracks::BEEF     then Palette::TRACK_BEEF_CRIMSON
      when Tracks::CHICKEN  then Palette::TRACK_CHICKEN_GOLD
      when Tracks::VEGGIE   then Palette::TRACK_VEGGIE_GREEN
      when Tracks::MUSHROOM then Palette::TRACK_MUSHROOM_VIOLET
      else                       Palette::TRACK_HUB_CREAM
      end
    end

    # Textless initial boot title screen (shown ONLY when loading the game for the first time):
    # `SOLO OASIS : UNLIMITED PLACES` title logo (`title_tex`, 1650x928 = 16:9) above the little
    # SoupJam 2026 logo (`boot_tex`) on a warm cream canvas while `starting_room` loads in behind it.
    def self.draw_boot_logo(boot_tex : Texture, title_tex : Texture) : Nil
      Citrine.clear_background(Palette::BOOT_CANVAS_CREAM)
      if title_tex.valid?
        tw = Config::BOOT_TITLE_W
        th = Config::BOOT_TITLE_H
        tx = (Config::SCREEN_WIDTH - tw) // 2 + Config::BOOT_TITLE_X_OFFSET
        title_tex.draw(tx, Config::BOOT_TITLE_Y, width: tw, height: th)
      end
      if boot_tex.valid?
        bw = Config::BOOT_LOGO_W
        bh = Config::BOOT_LOGO_H
        bx = (Config::SCREEN_WIDTH - bw) // 2 + Config::BOOT_LOGO_X_OFFSET
        boot_tex.draw(bx, Config::BOOT_LOGO_Y, width: bw, height: bh)
      end
      nil
    end

    # Diegetic room-to-room loading screen:
    # Fill-fitted `starting_room` sky texture + centered minimal loading bar with ONLY the centered
    # active soup track logo (or SoupJam 2026 logo when loading `starting_room`).
    def self.draw(
      target_room_id : Int32,
      progress_pct : Int32,
      anim_t : Float32,
      sky_tex : Texture,
      soups_sheet : SpriteSheet,
      boot_tex : Texture,
    ) : Nil
      pct = progress_pct.clamp(0, Config::MAX_PROGRESS_PCT)
      track = SoloOasisMeta.room_track(target_room_id)

      if sky_tex.valid?
        sky_tex.draw(0, 0, width: Config::SCREEN_WIDTH, height: Config::SCREEN_HEIGHT)
      else
        Citrine.clear_background(Palette::SKY_FALLBACK_BLUE)
      end

      bar_w = Config::LOAD_BAR_W
      bar_h = Config::LOAD_BAR_H
      bar_x = (Config::SCREEN_WIDTH - bar_w) // 2
      bar_y = Config::LOAD_BAR_Y
      pad = Config::LOAD_BAR_BORDER_PAD
      inset = Config::LOAD_BAR_INSET

      Citrine.draw_rectangle(bar_x - pad, bar_y - pad, bar_w + pad * 2, bar_h + pad * 2, Palette::LOAD_BAR_BORDER)
      Citrine.draw_rectangle(bar_x, bar_y, bar_w, bar_h, Palette::LOAD_BAR_TRACK)

      fill_w = ((bar_w - inset * 2) * pct) // Config::MAX_PROGRESS_PCT
      if fill_w > 0
        fill_col = track_fill_color(track)
        Citrine.draw_rectangle(bar_x + inset, bar_y + inset, fill_w, bar_h - inset * 2, fill_col)
        Citrine.draw_rectangle(bar_x + inset, bar_y + inset, fill_w, Config::LOAD_BAR_SHEEN_H, Palette::LOAD_BAR_SHEEN)
      end

      bob_y = (Math.sin(anim_t * Config::LOAD_BOB_FREQ).to_f32 * Config::LOAD_BOB_AMP).to_i32

      if target_room_id == Rooms::STARTING_ROOM || track == Tracks::HUB
        iw = Config::LOAD_HUB_ICON_W
        ih = Config::LOAD_HUB_ICON_H
        ix = (Config::SCREEN_WIDTH - iw) // 2 + Config::LOAD_HUB_ICON_X_OFFSET
        iy = bar_y - ih - Config::LOAD_HUB_ICON_GAP_Y + bob_y
        boot_tex.draw(ix, iy, width: iw, height: ih) if boot_tex.valid?
      elsif soups_sheet.valid?
        cell = (track - 1).clamp(0, Config::LOAD_MAX_SOUP_CELL)
        sz = Config::LOAD_TRACK_ICON_SIZE
        ix = (Config::SCREEN_WIDTH - sz) // 2
        iy = bar_y - sz - Config::LOAD_TRACK_ICON_GAP_Y + bob_y
        soups_sheet.draw(cell, ix, iy, width: sz, height: sz)
      end
      nil
    end
  end
end
