/* Arduino Uno interface: potentiometer A0, servo D9, 100 Hz timer. */
#include <Servo.h>
#include <avr/interrupt.h>
#include <util/atomic.h>

extern "C" float controllerStep(int adc, float *angle,
                                float *disturbance);

Servo motor;
volatile uint8_t sampleReady = 0;
static unsigned long sampleCount = 0;

/* Timer2 fires every millisecond; request one sample every 10 ms. */
ISR(TIMER2_COMPA_vect)
{
    static uint8_t ms = 0;
    if (++ms == 10) {
        ms = 0;
        sampleReady = 1;
    }
}

void setup()
{
    Serial.begin(115200);
    motor.attach(9);
    motor.write(90);
    Serial.println("time_s,angle_deg,setpoint_deg,control_deg,disturbance");

    // Timer2 CTC, 16 MHz / 64 / 250 = 1000 Hz.
    // Servo library uses Timer1 on Uno, leaving Timer2 for sampling.
    ATOMIC_BLOCK(ATOMIC_RESTORESTATE) {
        TCCR2A = 0;
        TCCR2B = 0;
        TCNT2 = 0;
        OCR2A = 249;
        TIFR2 = _BV(OCF2A);
        TIMSK2 = _BV(OCIE2A);
        TCCR2A = _BV(WGM21);
        TCCR2B = _BV(CS22);
    }
}

void loop()
{
    uint8_t ready;
    ATOMIC_BLOCK(ATOMIC_RESTORESTATE) {
        ready = sampleReady;
        sampleReady = 0;
    }
    if (!ready) return;

    float angle, disturbance;
    float u = controllerStep(analogRead(A0), &angle, &disturbance);
    motor.write((int)(90.0f + u + 0.5f));

    // Print 10 times/second; control calculations still run at 100 Hz.
    sampleCount++;
    if (sampleCount % 10 == 0) {
        Serial.print(sampleCount * 0.01f, 2);
        Serial.print(',');
        Serial.print(angle, 3);
        Serial.print(',');
        Serial.print(0.0f, 3);
        Serial.print(',');
        Serial.print(u, 3);
        Serial.print(',');
        Serial.println(disturbance, 3);
    }
}
