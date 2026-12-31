import sceneImage from "./assets/body.png";
import { height, knot, width } from "./assets/body.json";

const [x = 0, y = 0] = knot;

/** Where the knot on the toe is in the picture, as parts of its width and height. */
export const scene = { image: sceneImage, knotX: x / width, knotY: y / height };
