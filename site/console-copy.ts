import { definePlugin } from "@astrojs/starlight/expressive-code";
import { select } from "@astrojs/starlight/expressive-code/hast";

/** In a `console` block, the copy button copies the command without its output. */
export const consoleCopy = definePlugin({
  name: "Copy only the command",
  hooks: {
    postprocessRenderedBlock: ({ codeBlock, renderData }) => {
      if (codeBlock.language !== "console") return;
      const button = select("button[data-code]", renderData.blockAst);
      const command = codeBlock.getLine(0)?.text.replace(/^\$ /, "");
      if (button && command) button.properties.dataCode = command;
    },
  },
});
