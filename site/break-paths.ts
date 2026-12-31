import { definePlugin } from "@astrojs/starlight/expressive-code";
import { h, selectAll } from "@astrojs/starlight/expressive-code/hast";

/** A long address breaks after a slash, and not in the middle of a word. */
export const breakPaths = definePlugin({
  name: "Break after a slash",
  hooks: {
    postprocessRenderedLine: ({ renderData }) => {
      for (const span of selectAll("span", renderData.lineAst)) {
        span.children = span.children.flatMap((child): typeof span.children => {
          if (child.type !== "text") return [child];
          const parts = child.value.split(/(?<=\w\/)(?=\w)/);
          return parts.flatMap((value, i) =>
            i ? [h("wbr"), { type: "text", value }] : [{ type: "text", value }]
          );
        });
      }
    },
  },
});
