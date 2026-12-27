# Diegetic Double-Buffered PlayStation 2 Boot & Loading Screen Subsystem
#
# - Initial Boot -> `R00 (starting_room)`:
#   Displays ONLY the centered SoupJam 2026 boot logo (`boot.cbt`) on a warm cream canvas
#   with zero text while `starting_room` loads in behind it.
# - Room-to-Room Transitions across all 32 rooms:
#   Fill-fits the `starting_room` sunlit sky & clouds texture (`l_sky.cbt`) across 640x448,
#   paired with a clean diegetic loading bar carrying ONLY the active soup track logo
#   (`Beef`, `Chicken`, `Veggie`, or `Mushroom` from `l_soups.cbt`) — or the `SoupJam 2026`
#   logo (`boot.cbt`) when loading back into `starting_room`.

require "citrine"
require "citrine/math"
require "../generated/rooms_meta"
require "./ipc"

module SoloOasis
  class LoadingScreen
    SCREEN_W = 640
    SCREEN_H = 448

    def self.track_fill_color(track : Int32) : Color
      if track == 1
        Color.new(214_u8, 76_u8, 64_u8, 240_u8) # Beef crimson
      elsif track == 2
        Color.new(242_u8, 188_u8, 64_u8, 240_u8) # Chicken golden broth
      elsif track == 3
        Color.new(86_u8, 198_u8, 114_u8, 240_u8) # Veggie garden green
      elsif track == 4
        Color.new(188_u8, 92_u8, 232_u8, 240_u8) # Poisonous Mushroom violet
      else
        Color.new(255_u8, 250_u8, 236_u8, 240_u8) # Hub warm sunlight cream
      end
    end

    # Textless initial boot screen: centered SoupJam 2026 logo held on screen while `starting_room` loads in.
    def self.draw_boot_logo(boot_tex : Texture) : Nil
      Citrine.clear_background(Color.new(255_u8, 250_u8, 238_u8, 255_u8))
      if boot_tex.handle > 0_u32
        # Opaque-trimmed `boot.png` is 718x512 (aspect 1.4023) -> 364x260; +20px optical X offset centers
        # the soup bowl & "SOUP JAM 2026" visual mass (compensating for the small floating top-right 'p').
        bw = 364
        bh = 260
        bx = (SCREEN_W - bw) // 2 + 20
        by = (SCREEN_H - bh) // 2
        boot_tex.draw(bx, by, width: bw, height: bh)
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
      soups_tex : Texture,
      boot_tex : Texture,
    ) : Nil
      pct = progress_pct.clamp(0, 100)
      track = SoloOasisMeta.room_track(target_room_id)

      # 1. Fill-fitted `starting_room` sky background (`l_sky.cbt` center-cropped to exact 640:448 aspect)
      if sky_tex.handle > 0_u32
        sky_tex.draw(0, 0, width: SCREEN_W, height: SCREEN_H)
      else
        Citrine.clear_background(Color.new(58_u8, 106_u8, 152_u8, 255_u8))
      end

      # 2. Clean diegetic loading bar centered horizontally across lower sky (zero text)
      bar_w = 384
      bar_h = 14
      bar_x = (SCREEN_W - bar_w) // 2
      bar_y = 356

      # Soft translucent sky-shadow outer pill & frosted glass track
      Citrine.draw_rectangle(bar_x - 3, bar_y - 3, bar_w + 6, bar_h + 6, Color.new(18_u8, 36_u8, 58_u8, 145_u8))
      Citrine.draw_rectangle(bar_x, bar_y, bar_w, bar_h, Color.new(240_u8, 248_u8, 255_u8, 100_u8))

      fill_w = ((bar_w - 4) * pct) // 100
      if fill_w > 0
        fill_col = track_fill_color(track)
        Citrine.draw_rectangle(bar_x + 2, bar_y + 2, fill_w, bar_h - 4, fill_col)
        Citrine.draw_rectangle(bar_x + 2, bar_y + 2, fill_w, 3, Color.new(255_u8, 255_u8, 255_u8, 160_u8))
      end

      # 3. Active Soup Track Logo (or SoupJam 2026 logo when loading `starting_room`) centered directly on the loading bar!
      bob_y = (Math.sin(anim_t * 3.8_f32).to_f32 * 2.5_f32).to_i32

      if target_room_id == 0 || track == 0
        # Loading `starting_room`: opaque-trimmed SoupJam 2026 logo (`boot.cbt`, 1.4023 aspect -> 168x120)
        iw = 168
        ih = 120
        ix = (SCREEN_W - iw) // 2 + 9
        iy = bar_y - ih - 10 + bob_y
        if boot_tex.handle > 0_u32
          boot_tex.draw(ix, iy, width: iw, height: ih)
        end
      elsif soups_tex.handle > 0_u32
        # `l_soups.cbt` 2x2 opaque-trimmed, aspect-centered 128x128 cells:
        #   0=Beef (track 1), 1=Chicken (track 2), 2=Veggie (track 3), 3=Mushroom (track 4)
        cell = (track - 1).clamp(0, 3)
        cw = soups_tex.width // 2
        ch = soups_tex.height // 2
        sx = (cell % 2) * cw
        sy = (cell // 2) * ch

        iw = 128
        ih = 128
        ix = (SCREEN_W - iw) // 2
        iy = bar_y - ih - 4 + bob_y
        soups_tex.draw(
          ix, iy, width: iw, height: ih,
          src: Rect.new(sx.to_f32, sy.to_f32, cw.to_f32, ch.to_f32)
        )
      end
      nil
    end
  end
end
