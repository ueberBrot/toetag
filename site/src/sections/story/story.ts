import { move, rests, still } from "./pendulum.ts";

const story = document.querySelector<HTMLElement>("[data-story]")!;
const hang = story.querySelector<HTMLElement>("[data-hang]")!;
const tag = hang.querySelector<HTMLElement>(".tag")!;
const scene = story.querySelector<HTMLElement>("[data-scene]")!;
const knotY = Number(story.style.getPropertyValue("--knot-y"));
const strings = hang.querySelectorAll("[data-string] path");

const calm = matchMedia("(prefers-reduced-motion: reduce)");
/** The tag is above the steps here, and not beside them. */
const narrow = matchMedia(
  "(width < 40rem), (width < 60rem) and (height >= 40rem)"
);

document.documentElement.classList.add("js");
story.querySelector("fieldset")!.disabled = false;

/* What the tag says */

const setText = (selector: string, text: string) => {
  for (const element of story.querySelectorAll(selector)) {
    element.textContent = text;
  }
};

/** On a long string, the same push goes much further. This makes it smaller. */
const soften = (length: number) => Math.min(1, (400 / length) ** 1.5);

const swingNow = (speed: number, turn = 0) => {
  if (calm.matches) return;
  pendulum.swingSpeed += speed * soften(place().length);
  pendulum.turnSpeed += turn;
  wake();
};

for (const input of story.querySelectorAll<HTMLInputElement>(
  "input[name=bump]"
)) {
  const choose = () => {
    if (!input.checked) return;
    const bump = input.value;
    story.dataset.bump = bump;
    setText("[data-next]", input.dataset.version ?? "");
    setText("[data-title]", bump.charAt(0).toUpperCase() + bump.slice(1));
  };
  // After "back", the browser can bring back an earlier choice.
  choose();
  input.addEventListener("change", () => {
    choose();
    swingNow(-0.7, 60);
  });
}

const marks = [...story.querySelectorAll<HTMLElement>("[data-step-mark]")];
let hit = 0;

/** The step is the last one whose top is in the upper part of the window. */
const readStep = () => {
  const line = innerHeight * 0.55;
  const mark = marks.findLast((m) => m.getBoundingClientRect().top < line);
  const step = mark?.dataset.stepMark ?? "0";
  if (step === story.dataset.step) return;
  story.dataset.step = step;
  clearTimeout(hit);
  if (step === "3") {
    // The stamp hits the tag.
    hit = window.setTimeout(() => {
      pendulum.slackSpeed += 260;
      swingNow(-1.2, -170);
    }, 190);
  }
};

/* Where the tag is */

const pendulum = still();
let toeX = 0;
let toeY = 0;
let eyelet = 0;
let shift = 0;
let fall = 0;
let growth = 0;
let stop = 0;

const measure = () => {
  const style = getComputedStyle(tag);
  toeX = Number.parseFloat(style.left);
  eyelet = Number.parseFloat(style.transformOrigin.split(" ")[1] ?? "0");
  stop = Number.parseFloat(getComputedStyle(hang).top);
  toeY = scene.offsetTop + scene.offsetHeight * knotY;
  // In a low window, the tag only gets as large as the window lets it.
  growth =
    Math.min(
      Number(getComputedStyle(story).getPropertyValue("--tag-growth")),
      (innerHeight * 0.7) / tag.offsetHeight
    ) - 1;
  shift = narrow.matches ? 0 : Math.min(innerWidth * 0.22, 330);
  fall = narrow.matches
    ? 0
    : innerHeight / 2 -
      tag.offsetHeight * (growth + 1) * 0.42 -
      (stop + eyelet);
};

const ease = (part: number) => {
  const x = Math.max(0, Math.min(1, part));
  return x * x * (3 - 2 * x);
};

/**
 * The place of the tag, and the length of the string above it.
 *
 * At first, the tag belongs to the foot. When the toe leaves the window, the
 * string gets longer, and the tag comes along to the steps.
 */
const place = () => {
  const toe = story.getBoundingClientRect().top + toeY;
  const box = hang.getBoundingClientRect().top;
  const along = calm.matches
    ? Number(toe < -innerHeight * 0.3)
    : ease((-14 - toe) / (Math.min(innerHeight, 900) * 0.65));
  const y = eyelet + fall * along;
  // After the toe, the string comes from the edge of the window. At the end of
  // the story, the tag leaves with the page.
  const pivot =
    toe > -14 ? toe - box : Math.min(-14 - box, y - stop - eyelet - 14);
  return {
    along,
    x: toeX + shift * along,
    pivot,
    length: y - pivot,
    scale: 1 + growth * along,
  };
};

/* The finger that holds the tag, and where on the tag it is. */
const held = { finger: -1, angle: 0, turn: 0, reach: 0, speed: 0, time: 0 };
const isHeld = () => held.finger !== -1;

let wasAlong = -1;
const draw = () => {
  const { along, length, pivot, scale, x } = place();
  // Without motion, the tag does not travel. It fades in at its new place.
  if (calm.matches && wasAlong !== -1 && along !== wasAlong) {
    tag.animate({ opacity: [0, 1] }, { duration: 200, easing: "ease" });
  }
  wasAlong = along;
  const reach = Math.max(8, length + pendulum.slack);
  const endX = x + Math.sin(pendulum.swing) * reach;
  const endY = pivot + Math.cos(pendulum.swing) * reach;
  const angle = pendulum.tilt - pendulum.swing;

  tag.style.transform =
    `translate(${endX - toeX}px, ${endY - eyelet}px) ` +
    `perspective(1100px) rotate(${angle}rad) rotateY(${pendulum.turn}deg) scale(${scale})`;

  // On a phone, the text then goes away below the tag.
  hang.classList.toggle(
    "stuck",
    hang.getBoundingClientRect().top <= stop + 1
  );

  // A string that is not tight hangs through, and one in motion bends.
  const loose = Math.max(0, -pendulum.slack) * 0.7;
  const bend = Math.max(-26, Math.min(26, pendulum.swingSpeed * 5));
  const path =
    `M${x} ${pivot}Q${(x + endX) / 2 + bend + loose * 0.5} ` +
    `${(pivot + endY) / 2 + loose} ${endX} ${endY}`;
  for (const string of strings) string.setAttribute("d", path);
};

/* Time */

let frame = 0;
let last = 0;

const tick = (now: number) => {
  let time = Math.min(0.05, (now - last) / 1000 || 0.016);
  last = now;
  if (isHeld()) {
    // The tag gets in line with the string.
    pendulum.tilt *= 0.8;
  } else {
    const { length } = place();
    for (; time > 0; time -= 1 / 240) {
      move(pendulum, length, Math.min(time, 1 / 240));
    }
  }
  draw();
  if (isHeld() || !rests(pendulum)) {
    frame = requestAnimationFrame(tick);
  } else {
    Object.assign(pendulum, still());
    draw();
    frame = 0;
  }
};

const wake = () => {
  if (frame) return;
  last = performance.now();
  frame = requestAnimationFrame(tick);
};

/* Scrolling pulls on the string */

const limit = (value: number, most: number) =>
  Math.max(-most, Math.min(most, value));

let lastScroll = scrollY;
let lastDistance = 0;
let lastTime = 0;
addEventListener(
  "scroll",
  () => {
    readStep();
    const distance = scrollY - lastScroll;
    lastScroll = scrollY;
    if (calm.matches) {
      draw();
      return;
    }
    // Like in a train, only a change of the speed pushes the tag. Beside the
    // steps, the push is smaller, because the reader reads.
    const now = performance.now();
    const jolt = distance - (now - lastTime < 100 ? lastDistance : 0);
    lastDistance = distance;
    lastTime = now;
    const { along, length } = place();
    const before = pendulum.swingSpeed;
    pendulum.swingSpeed = limit(
      before + limit(jolt, 60) * (0.13 - 0.1 * along) * soften(length),
      Math.max(1.2 - 0.9 * along, Math.abs(before))
    );
    pendulum.turnSpeed += (pendulum.swingSpeed - before) * 34;
    wake();
  },
  { passive: true }
);

/* The reader can grab the tag */

/** Where the finger is, seen from the upper end of the string. */
const seen = (event: PointerEvent) => {
  const { length, pivot, x } = place();
  const box = hang.getBoundingClientRect();
  const dx = event.clientX - box.left - x;
  const dy = event.clientY - box.top - pivot;
  return { angle: Math.atan2(dx, dy), distance: Math.hypot(dx, dy), length };
};

const TURN = 2 * Math.PI;
/** Up to this angle, the tag follows the finger. After it, the string holds. */
const FREE = 1.2;

tag.addEventListener("pointerdown", (event) => {
  if (calm.matches || event.button !== 0 || isHeld()) return;
  const { angle, distance } = seen(event);
  held.finger = event.pointerId;
  held.angle = angle;
  held.turn = angle - pendulum.swing;
  held.reach = distance - pendulum.slack;
  held.speed = 0;
  held.time = performance.now();
  pendulum.swingSpeed = 0;
  tag.setPointerCapture(event.pointerId);
  tag.classList.add("held");
  wake();
});
tag.addEventListener("pointermove", (event) => {
  if (event.pointerId !== held.finger) return;
  const { angle, distance, length } = seen(event);
  // Above the knot, the angle goes on, and does not jump to the other side.
  held.angle +=
    angle - held.angle - Math.round((angle - held.angle) / TURN) * TURN;
  const raw = held.angle - held.turn;
  const past = Math.max(0, Math.abs(raw) - FREE);
  const swing = limit(raw, FREE) + Math.sign(raw) * Math.min(0.25, past * 0.2);
  const now = performance.now();
  held.speed =
    (swing - pendulum.swing) / (Math.max(8, now - held.time) / 1000);
  held.time = now;
  pendulum.swing = swing;
  // The string does not get longer. It only gives way a little.
  const pull = distance - held.reach;
  pendulum.slack = Math.max(8 - length, pull > 0 ? pull * 0.08 : pull);
});
const letGo = (event: PointerEvent) => {
  if (event.pointerId !== held.finger) return;
  held.finger = -1;
  tag.classList.remove("held");
  const rested = performance.now() - held.time > 60;
  const speed = event.type === "pointercancel" || rested ? 0 : held.speed;
  pendulum.swingSpeed = limit(speed, 7);
  pendulum.tiltSpeed = 0;
  pendulum.turnSpeed += pendulum.swingSpeed * 40;
  pendulum.slackSpeed = 0;
  wake();
};
tag.addEventListener("pointerup", letGo);
tag.addEventListener("pointercancel", letGo);

/* Start */

new ResizeObserver(() => {
  readStep();
  measure();
  draw();
}).observe(story);
calm.addEventListener("change", () => {
  Object.assign(pendulum, still());
  draw();
});

readStep();
measure();
draw();

// The light goes on when the picture is there. Then the tag drops.
const open = () => {
  story.classList.add("lit");
  if (calm.matches || story.dataset.step !== "0") return;
  story.classList.add("opening");
  pendulum.swing = 0.42;
  pendulum.turn = -30;
  wake();
};
scene.querySelector("img")!.decode().then(open, open);
