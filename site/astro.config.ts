import starlight from "@astrojs/starlight";
import { defineConfig } from "astro/config";
import linksValidator from "starlight-links-validator";

import { breakPaths } from "./break-paths.ts";
import { codeTheme } from "./code-theme.ts";
import { consoleCopy } from "./console-copy.ts";

export default defineConfig({
  site: "https://ueberbrot.github.io",
  base: "/toetag",
  trailingSlash: "always",
  devToolbar: { enabled: false },
  integrations: [
    starlight({
      title: "Toetag",
      description: "Versions and changelogs for Blood packages.",
      favicon: "/favicon.svg",
      components: {
        Head: "./src/components/docs/Head.astro",
        PageTitle: "./src/components/docs/PageTitle.astro",
        SiteTitle: "./src/components/docs/SiteTitle.astro",
        SocialIcons: "./src/components/docs/Github.astro",
        ThemeProvider: "./src/components/docs/Nothing.astro",
        ThemeSelect: "./src/components/docs/Nothing.astro",
      },
      customCss: ["./src/styles/docs.css"],
      disable404Route: true,
      editLink: {
        baseUrl: "https://github.com/ueberBrot/toetag/edit/main/site/",
      },
      expressiveCode: {
        defaultProps: { frame: "none", wrap: true },
        styleOverrides: {
          borderRadius: "var(--round)",
          borderWidth: "0",
          codeFontSize: "var(--size-code)",
          codePaddingBlock: "1.1rem",
          codePaddingInline: "1.3rem",
          frames: {
            tooltipSuccessBackground: "var(--bone)",
            tooltipSuccessForeground: "var(--ground)",
          },
        },
        plugins: [breakPaths, consoleCopy],
        themes: [codeTheme],
      },
      plugins: [linksValidator()],
      sidebar: [
        {
          label: "Start",
          items: [
            { slug: "docs" },
            { slug: "docs/changes" },
            { slug: "docs/release" },
          ],
        },
        {
          label: "Guides",
          items: [
            { slug: "docs/action" },
            { slug: "docs/workspaces" },
            { slug: "docs/pre-releases" },
            { slug: "docs/agents" },
          ],
        },
        {
          label: "Reference",
          items: [{ slug: "docs/commands" }, { slug: "docs/limits" }],
        },
      ],
    }),
  ],
});
