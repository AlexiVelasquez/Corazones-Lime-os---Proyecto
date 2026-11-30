import { defineRailway, github, mysql, project, service } from "railway/iac";

export default defineRailway(() => {
  const database = mysql("MySQL");

  const web = service("Corazones Limenos", {
    source: github("AlexiVelasquez/Corazones-Lime-os---Proyecto", {
      branch: "main",
    }),
    healthcheck: "/health.php",
    healthcheckTimeout: 180,
    replicas: 1,
    env: {
      DB_HOST: database.env.MYSQLHOST,
      DB_PORT: database.env.MYSQLPORT,
      DB_NAME: database.env.MYSQLDATABASE,
      DB_USER: database.env.MYSQLUSER,
      DB_PASSWORD: database.env.MYSQLPASSWORD,
      DB_AUTO_INIT: "1",
      TRUST_PROXY_HTTPS: "1",
    },
  });

  return project("corazones-limenos", {
    resources: [database, web],
  });
});
