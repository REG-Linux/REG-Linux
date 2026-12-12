/*
 * C version of Batocera's batocera-guncon3-calibrator (Python, which came
 * without a licence header): a "<name> calibrated" virtual gun (-32766..32767)
 * from a GunCon3, and its 5-point calibration started by holding the
 * calibration button 3 s. The measured ranges are applied to the virtual
 * device with evdev-joystick.
 *
 *   system-guncon3-calibrator DEVICE [CALIBRATION_BUTTON_CODE]
 *
 * The Python version spun on non-blocking reads (a full core while a gun was
 * plugged in); this one waits up to 50 ms for input between checks. It also
 * never cleared the measured points, so a second calibration reused the
 * first one's; they are cleared at each start here.
 */
#include <math.h>

#include "evdev-uinput.h"

static struct uout out;

/* --- the GunCon3 --- */

static struct gun {
	int fd, x, y, btn_left, btn_cal, cal_pressed, calibrate;
	double pressed_at;
	struct input_event queue[4096];	/* events to forward, oldest first */
	size_t head, tail;
} gun;

static void queue_push(const struct input_event *e)
{
	if (gun.tail - gun.head < sizeof(gun.queue) / sizeof(*gun.queue))
		gun.queue[gun.tail++ % (sizeof(gun.queue) / sizeof(*gun.queue))] = *e;
}

static const struct input_event *queue_pop(void)
{
	if (gun.head == gun.tail)
		return NULL;
	return &gun.queue[gun.head++ % (sizeof(gun.queue) / sizeof(*gun.queue))];
}

/*
 * Read what the gun sent, as Gun.read_input(). A read error (gun unplugged)
 * ends the program: udev starts a new one when the gun comes back. (The
 * Python version retried forever.)
 */
static void read_input(int wait_ms)
{
	struct input_event ev[64];
	int i, n;

	n = ev_read(gun.fd, ev, wait_ms && gun.head == gun.tail ? wait_ms : 0);
	for (i = 0; i < n; i++) {
		struct input_event *e = &ev[i];

		if (e->type == EV_ABS) {
			if (e->code == ABS_X)
				gun.x = e->value;
			if (e->code == ABS_Y)
				gun.y = e->value;
			queue_push(e);
		} else if (e->type == EV_KEY) {
			queue_push(e);
			if (e->code == gun.btn_cal) {
				if (e->value == 1) {
					puts("Btn_cal pressed");
					gun.cal_pressed = 1;
					gun.pressed_at = now();
				} else {
					puts("Btn_cal unpressed");
					gun.cal_pressed = 0;
				}
			}
			if (e->code == BTN_LEFT)
				gun.btn_left = e->value;
		}
	}
	if (gun.cal_pressed && now() - gun.pressed_at > 3) {
		gun.calibrate = 1;
		gun.cal_pressed = 0;
	}
}

/* --- the virtual gun --- */

static long p_last[2];

static void set_pointer(long x, long y)
{
	p_last[0] = x;
	p_last[1] = y;
	uo_write(&out, EV_ABS, ABS_X, x);
	uo_write(&out, EV_ABS, ABS_Y, y);
	uo_syn(&out);
}

/* 100 steps of 10 ms; each step starts from the truncated last position */
static void move_target(double to_x, double to_y)
{
	double inc_x = (to_x - p_last[0]) / 100, inc_y = (to_y - p_last[1]) / 100;
	int i;

	for (i = 0; i < 100; i++) {
		set_pointer((long)(p_last[0] + inc_x), (long)(p_last[1] + inc_y));
		nap(0.01);
		read_input(0);
	}
}

static void set_event(int type, int code, int value)
{
	uo_write(&out, type, code, value);
	uo_syn(&out);
}

/* --- calibration --- */

static const double points[5][2] = {
	{ 0, 0 },
	{ -32766 * 0.7, 32767 * 0.7 },
	{ 32766 * 0.7, 32767 * 0.7 },
	{ 32766 * 0.7, -32767 * 0.7 },
	{ -32766 * 0.7, -32767 * 0.7 },
};

static double dev_point[4][2], min_x, max_x, min_y, max_y;
static int ndev;

static void calculate(void)
{
	double min_xs = (dev_point[0][0] + dev_point[3][0]) / 2;
	double max_xs = (dev_point[1][0] + dev_point[2][0]) / 2;
	double max_ys = (dev_point[0][1] + dev_point[1][1]) / 2;
	double min_ys = (dev_point[2][1] + dev_point[3][1]) / 2;
	double cx = (max_xs + min_xs) / 2, cy = (max_ys + min_ys) / 2;

	min_x = cx - (cx - min_xs) / 0.7;
	max_x = cx + (max_xs - cx) / 0.7;
	min_y = cy - (cy - min_ys) / 0.7;
	max_y = cy + (max_ys - cy) / 0.7;
}

/* evdev-joystick reads the values with atoi(): only the integer part counts */
static void apply_calibration(void)
{
	char cmd[512];

	snprintf(cmd, sizeof(cmd), "evdev-joystick --e %s -a 0 --minimum %ld --maximum %ld ",
		 out.path, (long)min_x, (long)max_x);
	if (system(cmd) == -1)
		perror("evdev-joystick");
	snprintf(cmd, sizeof(cmd), "evdev-joystick --e %s -a 1 --minimum %ld --maximum %ld ",
		 out.path, (long)min_y, (long)max_y);
	if (system(cmd) == -1)
		perror("evdev-joystick");
}

int main(int argc, char **argv)
{
	const struct input_event *e;
	struct input_absinfo abs = { .minimum = -32766, .maximum = 32767, .resolution = 1 };
	char name[256], label[300];
	int step = 0, calibrated = 0;

	setvbuf(stdout, NULL, _IOLBF, 0);
	if (argc != 2 && argc != 3) {
		puts("mising device argument");
		return 1;
	}
	gun.btn_cal = argc == 3 ? atoi(argv[2]) : BTN_RIGHT;
	printf("Dev: %s\n", argv[1]);
	printf("Btn calibration%d\n", gun.btn_cal);

	gun.fd = ev_open(argv[1]);
	ev_name(gun.fd, name, sizeof(name));

	uo_open(&out);
	uo_abs(&out, ABS_X, &abs);
	uo_abs(&out, ABS_Y, &abs);
	uo_all_keys_but_tools(&out);
	snprintf(label, sizeof(label), "%s calibrated", name);
	uo_create(&out, label);

	puts("Init while");
	for (;;) {
		if (!gun.calibrate) {
			read_input(50);
			if ((e = queue_pop()))
				set_event(e->type, e->code, e->value);
			continue;
		}

		/* calibration button held: calibrate */
		if (calibrated) {	/* reset values */
			min_x = min_y = -32766;
			max_x = max_y = 36767;
			apply_calibration();
			calibrated = 0;
		}
		if (step == 0) {
			puts("Calibrate");
			ndev = 0;
			set_event(EV_KEY, KEY_CONFIG, 1);
			calibrated = 0;
			move_target(points[0][0], points[0][1]);	/* to the center */
			step++;
		}
		read_input(50);
		if (gun.btn_left == 1) {
			puts("btn trigger = 1");
			if (step > 1) {
				printf("Value x:%dValue y:%dcalibration_step%d\n", gun.x, gun.y, step);
				if (ndev < 4) {
					dev_point[ndev][0] = gun.x;
					dev_point[ndev][1] = gun.y;
				}
				ndev++;
			}
			if (step < 5)
				move_target(points[step][0], points[step][1]);
			step++;
			while (gun.btn_left == 1)
				read_input(50);
			puts("btn_trigger = 0");
		}
		if (step > 5) {
			puts("Calibrated step 5");
			gun.calibrate = 0;
			step = 0;
			set_event(EV_KEY, KEY_CONFIG, 0);
			nap(1);
			calculate();
			apply_calibration();
			calibrated = 1;
		}
	}
}
