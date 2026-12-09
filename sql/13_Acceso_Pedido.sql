USE [KFC_Local];
GO
IF OBJECT_ID(N'kfc.acceso_pedido', N'U') IS NULL
BEGIN
  CREATE TABLE kfc.acceso_pedido (
    pedido uniqueidentifier NOT NULL CONSTRAINT PK_acceso_pedido PRIMARY KEY
      CONSTRAINT FK_acceso_pedido_pedido REFERENCES kfc.pedido(id),
    token_hash binary(32) NOT NULL
  );
END;
GO
IF DATABASE_PRINCIPAL_ID(N'kfc_backend') IS NOT NULL
BEGIN
  GRANT SELECT, INSERT ON OBJECT::kfc.acceso_pedido TO kfc_backend;
END;
GO
