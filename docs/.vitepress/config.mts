import { defineConfig } from "vitepress";

export default defineConfig({
  title: "HMLabs Gaming Release Workflows",
  description: "Reusable GitHub Actions workflows, templates, and scripts for Minecraft releases",
  themeConfig: {
    editLink: {
      pattern: "https://github.com/HMLabs-Gaming/release-workflows/edit/main/docs/:path",
    },
    sidebar: [
      {
        text: "Documentation",
        items: [
          { text: "Overview", link: "/" },
          { text: "Setup", link: "/setup" },
          { text: "Naming", link: "/naming" },
          { text: "Secrets", link: "/secrets" },
          { text: "Platform Publishing", link: "/platform-publishing" },
          { text: "Examples", link: "/examples" },
          { text: "Contributing and Maintenance", link: "/contributing" },
          { text: "Migration", link: "/migration" },
          { text: "Troubleshooting", link: "/troubleshooting" },
        ],
      },
    ],

    search: {
      provider: "local",
    },

    socialLinks: [
      {
        icon: "github",
        link: "https://github.com/HMLabs-Gaming/release-workflows",
      },
    ],
  },
});
