/*
 * reglinux-progress: a full-screen progress page for long shell tasks.
 *
 * usage: reglinux-progress <status-file> [title]
 *
 * The task (a shell script) writes one line to <status-file> whenever its
 * state changes; this program only reads that file and draws it. It does no
 * work of its own: if it cannot start, or dies, the task carries on.
 *
 * Status line (the last line of the file is used):
 *   <state>|<text>|<detail>
 *   state = 0..100   percentage: a bar, "42 %"
 *           -        working, no percentage: a moving bar
 *           done     finished: shown for 2 s, then exit 0
 *           fail     failed: <text> is the reason; any button (or 60 s) exits 1
 *   detail (optional) a second, smaller line, e.g. "31 / 115 MB"
 *
 * Drawn with the SDL software renderer so that it depends on no GPU driver.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include <SDL.h>
#include <SDL_ttf.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define LINE_MAX_LEN 512
#define DONE_MS 2000
#define FAIL_TIMEOUT_MS 60000
#define POLL_MS 200

static const char *font_paths[] = {
	"/usr/share/fonts/dejavu/DejaVuSans.ttf",
	"/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
	"/usr/share/fonts/truetype/droid/DroidSansFallback.ttf",
	NULL,
};

static const char *bold_paths[] = {
	"/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf",
	"/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
	NULL,
};

struct status {
	int pct;	/* 0..100, -1 working, -2 done, -3 fail, -4 nothing yet */
	char text[LINE_MAX_LEN];
	char detail[LINE_MAX_LEN];
};

static TTF_Font *open_font(const char **paths, int size)
{
	for (int i = 0; paths[i]; i++) {
		TTF_Font *f = TTF_OpenFont(paths[i], size);
		if (f)
			return f;
	}
	return NULL;
}

/* Last non-empty line of the file into st; returns 1 when it changed. */
static int read_status(const char *path, struct status *st)
{
	char buf[LINE_MAX_LEN], last[LINE_MAX_LEN] = "";
	FILE *f = fopen(path, "r");
	if (!f)
		return 0;
	while (fgets(buf, sizeof(buf), f)) {
		buf[strcspn(buf, "\r\n")] = '\0';
		if (buf[0])
			memcpy(last, buf, sizeof(last));
	}
	fclose(f);
	if (!last[0])
		return 0;

	struct status n = { .pct = -1 };
	char *text = strchr(last, '|');
	char *detail = NULL;
	if (text) {
		*text++ = '\0';
		detail = strchr(text, '|');
		if (detail)
			*detail++ = '\0';
	}
	if (!strcmp(last, "done"))
		n.pct = -2;
	else if (!strcmp(last, "fail"))
		n.pct = -3;
	else if (!strcmp(last, "-"))
		n.pct = -1;
	else {
		n.pct = atoi(last);
		if (n.pct < 0)
			n.pct = 0;
		if (n.pct > 100)
			n.pct = 100;
	}
	snprintf(n.text, sizeof(n.text), "%s", text ? text : "");
	snprintf(n.detail, sizeof(n.detail), "%s", detail ? detail : "");

	if (n.pct == st->pct && !strcmp(n.text, st->text) && !strcmp(n.detail, st->detail))
		return 0;
	*st = n;
	return 1;
}

/* Text centred at y, wrapped at max_w (a word longer than that, e.g. a
 * path, is shrunk to fit); returns the height drawn. */
static int draw_text(SDL_Renderer *r, TTF_Font *font, const char *s, SDL_Color c,
		     int cx, int y, int max_w)
{
	if (!font || !s || !s[0])
		return 0;
	TTF_SetFontWrappedAlign(font, TTF_WRAPPED_ALIGN_CENTER);
	SDL_Surface *surf = TTF_RenderUTF8_Blended_Wrapped(font, s, c, (Uint32)max_w);
	if (!surf)
		return 0;
	SDL_Texture *tex = SDL_CreateTextureFromSurface(r, surf);
	SDL_Rect dst = { 0, y, surf->w, surf->h };
	if (dst.w > max_w) {
		dst.h = dst.h * max_w / dst.w;
		dst.w = max_w;
	}
	dst.x = cx - dst.w / 2;
	if (tex) {
		SDL_RenderCopy(r, tex, NULL, &dst);
		SDL_DestroyTexture(tex);
	}
	SDL_FreeSurface(surf);
	return dst.h;
}

int main(int argc, char **argv)
{
	if (argc < 2) {
		fprintf(stderr, "usage: %s <status-file> [title]\n", argv[0]);
		return 2;
	}
	const char *path = argv[1];
	const char *title = argc > 2 ? argv[2] : "";

	if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_GAMECONTROLLER | SDL_INIT_JOYSTICK) != 0) {
		fprintf(stderr, "reglinux-progress: SDL_Init: %s\n", SDL_GetError());
		return 2;
	}
	if (TTF_Init() != 0) {
		fprintf(stderr, "reglinux-progress: TTF_Init: %s\n", TTF_GetError());
		SDL_Quit();
		return 2;
	}
	SDL_ShowCursor(SDL_DISABLE);

	/* Opened at the display's size: full screen even where the compositor
	 * does not resize fullscreen windows. */
	SDL_DisplayMode mode;
	int win_w = 640, win_h = 480;
	if (SDL_GetDesktopDisplayMode(0, &mode) == 0 && mode.w > 0 && mode.h > 0) {
		win_w = mode.w;
		win_h = mode.h;
	}
	SDL_Window *win = SDL_CreateWindow("REG-Linux", SDL_WINDOWPOS_UNDEFINED,
					   SDL_WINDOWPOS_UNDEFINED, win_w, win_h,
					   SDL_WINDOW_FULLSCREEN_DESKTOP);
	if (!win) {
		fprintf(stderr, "reglinux-progress: window: %s\n", SDL_GetError());
		TTF_Quit();
		SDL_Quit();
		return 2;
	}
	SDL_Renderer *ren = SDL_CreateRenderer(win, -1, SDL_RENDERER_SOFTWARE);
	if (!ren) {
		fprintf(stderr, "reglinux-progress: renderer: %s\n", SDL_GetError());
		SDL_DestroyWindow(win);
		TTF_Quit();
		SDL_Quit();
		return 2;
	}

	/* Pads: open them so that any button can close the failure page. */
	for (int i = 0; i < SDL_NumJoysticks(); i++) {
		if (SDL_IsGameController(i))
			SDL_GameControllerOpen(i);
		else
			SDL_JoystickOpen(i);
	}

	int w = 0, h = 0, fonts_h = 0;
	TTF_Font *f_title = NULL, *f_text = NULL, *f_small = NULL;
	struct status st = { .pct = -4 };
	Uint32 end_at = 0, last_poll = 0;
	int rc = 0, running = 1, dirty = 1;

	while (running) {
		SDL_Event e;
		while (SDL_PollEvent(&e)) {
			if (e.type == SDL_QUIT)
				running = 0;
			else if (e.type == SDL_WINDOWEVENT)
				dirty = 1;
			else if (st.pct == -3 &&
				 (e.type == SDL_CONTROLLERBUTTONDOWN || e.type == SDL_JOYBUTTONDOWN ||
				  e.type == SDL_KEYDOWN))
				running = 0;
		}

		Uint32 now = SDL_GetTicks();
		if (now - last_poll >= POLL_MS) {
			last_poll = now;
			if (read_status(path, &st)) {
				dirty = 1;
				if (st.pct == -2) {
					end_at = now + DONE_MS;
					rc = 0;
				} else if (st.pct == -3) {
					end_at = now + FAIL_TIMEOUT_MS;
					rc = 1;
				} else
					end_at = 0;
			}
		}
		if (end_at && SDL_TICKS_PASSED(now, end_at))
			running = 0;

		SDL_GetRendererOutputSize(ren, &w, &h);
		if (h != fonts_h && h > 0) {
			if (f_title) TTF_CloseFont(f_title);
			if (f_text) TTF_CloseFont(f_text);
			if (f_small) TTF_CloseFont(f_small);
			/* scaled with the screen, but readable on 320x240 */
			int t_px = h / 11 > 20 ? h / 11 : 20;
			int m_px = h / 18 > 15 ? h / 18 : 15;
			int s_px = h / 24 > 12 ? h / 24 : 12;
			f_title = open_font(bold_paths, t_px);
			if (!f_title)
				f_title = open_font(font_paths, t_px);
			f_text = open_font(font_paths, m_px);
			f_small = open_font(font_paths, s_px);
			fonts_h = h;
			dirty = 1;
		}

		/* The moving bar needs frames; the rest only on change. */
		if (st.pct == -1)
			dirty = 1;
		if (!dirty) {
			SDL_Delay(30);
			continue;
		}
		dirty = 0;

		SDL_Color white = { 235, 235, 235, 255 };
		SDL_Color grey = { 160, 160, 160, 255 };
		SDL_Color red = { 240, 110, 100, 255 };
		SDL_Color green = { 120, 210, 130, 255 };
		int cx = w / 2, max_w = w * 9 / 10;

		SDL_SetRenderDrawColor(ren, 16, 18, 24, 255);
		SDL_RenderClear(ren);

		int y = h / 8;
		y += draw_text(ren, f_title, title, white, cx, y, max_w) + h / 14;

		const char *text = st.pct == -4 ? "Starting..." : st.text;
		SDL_Color tc = st.pct == -3 ? red : st.pct == -2 ? green : white;
		y += draw_text(ren, f_text, text, tc, cx, y, max_w) + h / 20;

		if (st.pct >= -1 || st.pct == -4) {
			SDL_Rect bar = { w / 10, y, w * 8 / 10, h / 22 };
			SDL_SetRenderDrawColor(ren, 60, 64, 76, 255);
			SDL_RenderFillRect(ren, &bar);
			SDL_SetRenderDrawColor(ren, 90, 160, 240, 255);
			if (st.pct >= 0) {
				SDL_Rect fill = bar;
				fill.w = bar.w * st.pct / 100;
				SDL_RenderFillRect(ren, &fill);
			} else {
				/* a block sliding back and forth */
				int block = bar.w / 5, span = bar.w - block;
				int t = (int)(now / 8 % (unsigned)(2 * span));
				SDL_Rect fill = bar;
				fill.w = block;
				fill.x = bar.x + (t < span ? t : 2 * span - t);
				SDL_RenderFillRect(ren, &fill);
			}
			y += bar.h + h / 30;

			char line[LINE_MAX_LEN + 16];
			if (st.pct >= 0 && st.detail[0])
				snprintf(line, sizeof(line), "%d %%   %s", st.pct, st.detail);
			else if (st.pct >= 0)
				snprintf(line, sizeof(line), "%d %%", st.pct);
			else
				snprintf(line, sizeof(line), "%s", st.detail);
			draw_text(ren, f_small, line, grey, cx, y, max_w);
		} else {
			y += draw_text(ren, f_small, st.detail, grey, cx, y, max_w) + h / 12;
			if (st.pct == -3)
				draw_text(ren, f_small, "Press any button to go back", white, cx,
					  y > h * 3 / 4 ? y : h * 3 / 4, max_w);
		}

		SDL_RenderPresent(ren);
		SDL_Delay(st.pct == -1 ? 30 : 50);
	}

	if (f_title) TTF_CloseFont(f_title);
	if (f_text) TTF_CloseFont(f_text);
	if (f_small) TTF_CloseFont(f_small);
	SDL_DestroyRenderer(ren);
	SDL_DestroyWindow(win);
	TTF_Quit();
	SDL_Quit();
	return rc;
}
