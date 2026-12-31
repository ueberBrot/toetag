const base = import.meta.env.BASE_URL.replace(/\/$/u, "");

export const home = `${base}/`;
export const docs = (page = "") => `${base}/docs/${page ? `${page}/` : ""}`;
export const file = (path: string) => `${base}/${path}`;

export const website = "https://ueberbrot.github.io/toetag";
export const github = "https://github.com/ueberBrot/toetag";
export const blood = "https://blood-lang.org";

export const install = `curl -fsSL ${github}/releases/latest/download/install.sh | sh`;
