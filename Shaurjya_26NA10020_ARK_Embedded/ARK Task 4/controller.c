/* Task 4B: self-written PID and simulated single-axis platform (C). */
#include <math.h>

#define DT 0.01f               /* 100 Hz: 10 ms per sample */
#define N 5                    /* Moving average window */
#define SETPOINT 0.0f
#define LIMIT 60.0f            /* Servo correction: -60 to +60 degrees */

static const float Kp = 2.0f;
static const float Ki = 2.0f;
static const float Kd = 0.7f;

static float theta = 0.0f;     /* Simulated platform angle */
static float omega = 0.0f;     /* Simulated angular velocity */
static float integral = 0.0f;
static float previousError = 0.0f;
static float history[N] = {0};
static int index = 0;

static float clamp(float x, float low, float high)
{
    if (x < low) return low;
    if (x > high) return high;
    return x;
}

static float filter(float sample)
{
    history[index] = sample;
    index = (index + 1) % N;
    float sum = 0.0f;
    for (int i = 0; i < N; i++) sum += history[i];
    return sum / N;
}

/* Return signed servo correction; output angle and disturbance by pointer. */
float controllerStep(int adc, float *angle, float *disturbance)
{
    /* Potentiometer applies an external disturbance to the model. */
    float d = adc * (90.0f / 1023.0f) - 45.0f;
    if (fabsf(d) < 0.5f) d = 0.0f;

    /* Simulated tilt sensor, followed by a moving average filter. */
    float measured = filter(theta);
    float error = SETPOINT - measured;

    /* Discrete PID: proportional, integral and derivative. */
    float nextIntegral = integral + error * DT;
    float derivative = (error - previousError) / DT;
    float raw = Kp * error + Ki * nextIntegral + Kd * derivative;

    /* Anti-windup: integrate only when actuator is not saturated,
       or when the error would move the command back into range. */
    if ((raw >= -LIMIT && raw <= LIMIT) ||
        (raw > LIMIT && error < 0.0f) ||
        (raw < -LIMIT && error > 0.0f)) {
        integral = nextIntegral;
    }
    float u = clamp(Kp * error + Ki * integral + Kd * derivative,
                    -LIMIT, LIMIT);
    previousError = error;

    /* Educational software plant:
       angular acceleration = actuator effect - damping + disturbance.
       This is NOT a calibrated physical drone or servo model. */
    float acceleration = 4.0f * u - 3.0f * omega + 2.0f * d;
    omega = omega + acceleration * DT;
    theta = theta + omega * DT;

    *angle = measured;
    *disturbance = d;
    return u;                 /* 0 means the servo is at 90 degrees */
}
