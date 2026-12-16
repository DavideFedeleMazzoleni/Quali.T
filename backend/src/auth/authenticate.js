import jwt from "jsonwebtoken";

export function authenticate(req, res, next) {
  const authorization = req.get("authorization") ?? "";
  const [scheme, token, ...extra] = authorization.split(" ");

  if (scheme !== "Bearer" || !token || extra.length > 0) {
    return res.status(401).json({ error: "Autenticazione richiesta." });
  }

  const secret = process.env.JWT_SECRET;
  if (!secret) {
    return next(new Error("La variabile JWT_SECRET non è configurata."));
  }

  try {
    const claims = jwt.verify(token, secret, { algorithms: ["HS256"] });

    if (
      typeof claims !== "object" ||
      !Number.isSafeInteger(Number(claims.sub)) ||
      claims.role !== "negoziante"
    ) {
      return res.status(403).json({ error: "Token non valido per un negoziante." });
    }

    req.auth = {
      idNegozio: Number(claims.sub),
      role: claims.role,
    };

    return next();
  } catch (error) {
    if (
      error.name === "JsonWebTokenError" ||
      error.name === "TokenExpiredError" ||
      error.name === "NotBeforeError"
    ) {
      return res.status(401).json({ error: "Token non valido o scaduto." });
    }

    return next(error);
  }
}
