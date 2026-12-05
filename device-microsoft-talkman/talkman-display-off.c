/*
 * talkman-display-off: power the Lumia 950 display down for the rest of the
 * boot. The 6.16 kernel has no display driver, so the UEFI's display setup
 * keeps running: the MDP pushes the framebuffer to the command-mode panel
 * every frame (ping-pong 0 auto-refresh, INTF1/INTF2 timing engines for the
 * dual DSI links), and the panel stays powered. Measured: stopping the
 * pipeline and holding the panel in reset saves about 106 mA. The screen can
 * only come back with a reboot.
 *
 * Only these registers are written:
 *   MDP (MSM8994 MDP5 v1.10 at 0xfd901000):
 *     PP0 AUTOREFRESH_CONFIG  0xfd971030 <- 0
 *     INTF1 TIMING_ENGINE_EN  0xfd96b800 <- 0
 *     INTF2 TIMING_ENGINE_EN  0xfd96c000 <- 0
 *   TLMM GPIO 78 (panel reset, active low): IN_OUT 0xfd5114e4 out bit cleared,
 *     only if CFG 0xfd5114e0 says it is a GPIO output (as the UEFI leaves it).
 */
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <sys/mman.h>
#include <unistd.h>

static int fd;

static volatile uint32_t *map(uint64_t addr)
{
	long ps = sysconf(_SC_PAGESIZE);
	uint64_t base = addr & ~((uint64_t)ps - 1);
	void *m = mmap(NULL, ps, PROT_READ | PROT_WRITE, MAP_SHARED, fd, (off_t)base);

	if (m == MAP_FAILED)
		return NULL;
	return (volatile uint32_t *)((char *)m + (addr - base));
}

static int write_reg(const char *what, uint64_t addr, uint32_t val)
{
	volatile uint32_t *r = map(addr);

	if (!r) {
		fprintf(stderr, "%s: cannot map 0x%llx\n", what, (unsigned long long)addr);
		return 1;
	}
	printf("%-24s 0x%08x -> ", what, *r);
	*r = val;
	printf("0x%08x\n", *r);
	return 0;
}

int main(void)
{
	volatile uint32_t *cfg, *io;
	int ret = 0;

	fd = open("/dev/mem", O_RDWR | O_SYNC);
	if (fd < 0) {
		perror("open /dev/mem");
		return 1;
	}

	/* Stop the frame push first, then power the panel down. */
	ret |= write_reg("PP0 autorefresh", 0xfd971030, 0);
	ret |= write_reg("INTF1 timing engine", 0xfd96b800, 0);
	ret |= write_reg("INTF2 timing engine", 0xfd96c000, 0);

	cfg = map(0xfd5114e0);
	io = map(0xfd5114e4);
	if (!cfg || !io) {
		fprintf(stderr, "cannot map TLMM GPIO 78\n");
		return 1;
	}
	/* func (bits 5:2) must be 0 = GPIO and OE (bit 9) set. */
	if (((*cfg >> 2) & 0xf) != 0 || !((*cfg >> 9) & 1)) {
		fprintf(stderr, "GPIO 78 cfg 0x%08x is not a GPIO output: panel left as is\n", *cfg);
		return 1;
	}
	printf("%-24s 0x%08x -> ", "GPIO 78 (panel reset)", *io);
	*io = *io & ~0x2u;
	printf("0x%08x\n", *io);
	return ret;
}
