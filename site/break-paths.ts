import { definePlugin } from "@astrojs/starlight/expressive-code";
import { h, selectAll } from "@astrojs/starlight/expressive-code/hast";

/**
 * A long address breaks after a slash, and not in the middle of a word. A flag
 * does not break after its hyphens.
 */
export const breakPaths = definePlugin({
  name: "Break after a slash",
  hooks: {
    postprocessRenderedLine: ({ renderData }) => {
      for (const span of selectAll("span", renderData.lineAst)) {
        span.children = span.children.flatMap((child): typeof span.children => {
          if (child.type !== "text") return [child];
          const parts = child.value.split(
            /(?<=\w\/)(?=\w)|(?<=^|\s)(?=-)|(?<=(?:^|\s)-\S*)(?=\s)/
          );
          return parts.flatMap((value, i): typeof span.children => {
            const text = { type: "text" as const, value };
            if (value.startsWith("-")) return [h("span.flag", [text])];
            return i && parts[i - 1]?.endsWith("/") ? [h("wbr"), text] : [text];
          });
        });
      }
    },
  },
});
