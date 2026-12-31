/** The tag on its string: a pendulum that can also be pulled away from its place. */
export interface Pendulum {
  /** The angle of the string, in radians. */
  swing: number;
  swingSpeed: number;
  /** How far the tag turns on the string, in radians. */
  tilt: number;
  tiltSpeed: number;
  /** The turn around the string, in degrees. */
  turn: number;
  turnSpeed: number;
  /** How much shorter or longer the string looks than it is, in pixels. */
  slack: number;
  slackSpeed: number;
}

export const still = (): Pendulum => ({
  swing: 0,
  swingSpeed: 0,
  tilt: 0,
  tiltSpeed: 0,
  turn: 0,
  turnSpeed: 0,
  slack: 0,
  slackSpeed: 0,
});

const limit = (value: number, most: number) =>
  Math.max(-most, Math.min(most, value));

/** Moves the pendulum by `time` seconds. A longer string swings more slowly. */
export const move = (tag: Pendulum, length: number, time: number) => {
  const pull = 5200 / Math.max(180, Math.min(620, length + 120));
  const before = tag.swingSpeed;
  tag.swingSpeed +=
    (-pull * Math.sin(tag.swing) - 3.2 * tag.swingSpeed) * time;
  tag.swingSpeed = limit(tag.swingSpeed, 9);
  tag.swing = limit(tag.swing + tag.swingSpeed * time, 1.45);

  // The tag is a second, lighter pendulum. It comes a little late.
  tag.tiltSpeed +=
    (-95 * tag.tilt - 7 * tag.tiltSpeed) * time -
    0.55 * (tag.swingSpeed - before);
  tag.tilt = limit(tag.tilt + tag.tiltSpeed * time, 0.7);

  tag.turnSpeed += (-38 * tag.turn - 4.6 * tag.turnSpeed) * time;
  tag.turn = limit(tag.turn + tag.turnSpeed * time, 55);

  tag.slackSpeed += (-420 * tag.slack - 17 * tag.slackSpeed) * time;
  tag.slack += tag.slackSpeed * time;
};

export const rests = (tag: Pendulum) =>
  Math.abs(tag.swing) < 0.0008 &&
  Math.abs(tag.swingSpeed) < 0.004 &&
  Math.abs(tag.tilt) < 0.0008 &&
  Math.abs(tag.tiltSpeed) < 0.004 &&
  Math.abs(tag.turn) < 0.05 &&
  Math.abs(tag.turnSpeed) < 0.2 &&
  Math.abs(tag.slack) < 0.1 &&
  Math.abs(tag.slackSpeed) < 1;
