import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import App from "./App.jsx";
import Personal from "./Personal.jsx";
createRoot(document.getElementById("root")).render(
  <StrictMode>
    {window.location.pathname.startsWith("/personal") ? <Personal /> : <App />}
  </StrictMode>,
);
