#include <stdint.h>

extern "C" {
extern uint32_t _estack, _sidata, _sdata, _edata, _sbss, _ebss;
extern "C" void Reset_Handler(void);
void Default_Handler(void) { for (;;) { __asm volatile("wfi"); } }
void HardFault_Handler(void) { for (;;) { __asm volatile("bkpt #0"); } }

__attribute__((section(".isr_vector"), used))
const uintptr_t ISR_VECTOR[16] = {
    (uintptr_t)&_estack, (uintptr_t)Reset_Handler, (uintptr_t)Default_Handler, (uintptr_t)HardFault_Handler,
    (uintptr_t)Default_Handler, (uintptr_t)Default_Handler, (uintptr_t)Default_Handler, 0,
    0, 0, 0, (uintptr_t)Default_Handler,
    (uintptr_t)Default_Handler, 0, (uintptr_t)Default_Handler, (uintptr_t)Default_Handler,
};

static inline uint32_t mmio_r(uint32_t a) { return *reinterpret_cast<volatile uint32_t *>(a); }
static inline void mmio_w(uint32_t a, uint32_t v) { *reinterpret_cast<volatile uint32_t *>(a) = v; }

static void delay_ms(uint32_t ms) {
    for (uint32_t o = ms; o > 0; o--)
        for (uint32_t i = 4000; i > 0; i--)
            __asm volatile("nop");
}

static void sos_step(uint32_t step, bool &on, uint32_t &ms) {
    uint32_t s = step % 18u;
    if (s < 6u) { on = ((s % 2u) == 0u); ms = 150u; }
    else if (s < 12u) { on = ((s % 2u) == 0u); ms = on ? 450u : 150u; }
    else { on = ((s % 2u) == 0u); ms = (s == 17u) ? 900u : 150u; }
}

void Reset_Handler(void) {
    for (uint32_t *s = &_sidata, *d = &_sdata; d < &_edata; ) *d++ = *s++;
    for (uint32_t *b = &_sbss; b < &_ebss; ) *b++ = 0;
    mmio_w(0x40023830u, mmio_r(0x40023830u) | 1u);
    mmio_w(0x40020000u, (mmio_r(0x40020000u) & ~(3u << 10)) | (1u << 10));
    uint32_t step = 0;
    for (;;) {
        bool on = false;
        uint32_t ms = 0;
        sos_step(step, on, ms);
        mmio_w(0x40020018u, on ? (1u << 5) : (1u << 21));
        delay_ms(ms);
        step = (step + 1u) % 18u;
    }
}
}
