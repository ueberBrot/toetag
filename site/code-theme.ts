import { ExpressiveCodeTheme } from "@astrojs/starlight/expressive-code";

export const codeTheme = new ExpressiveCodeTheme({
  name: "toetag",
  type: "dark",
  colors: {
    "editor.background": "#0e0e13",
    "editor.foreground": "#efe9db",
  },
  tokenColors: [
    {
      scope: ["comment", "punctuation.definition.comment"],
      settings: { foreground: "#a0988f" },
    },
    {
      scope: ["string", "support.type.property-name", "entity.name.tag"],
      settings: { foreground: "#e3cfa6" },
    },
    { scope: ["string.unquoted"], settings: { foreground: "#efe9db" } },
    {
      scope: ["keyword", "storage", "constant.language", "constant.numeric"],
      settings: { foreground: "#ff7480" },
    },
  ],
});
