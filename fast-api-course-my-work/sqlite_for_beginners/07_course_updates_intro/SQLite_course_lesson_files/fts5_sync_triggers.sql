-- Keep the product_search FTS5 index in step with products (Full-text search lesson)
CREATE TRIGGER products_ai AFTER INSERT ON products BEGIN
  INSERT INTO product_search(rowid, product_name) VALUES (new.product_id, new.product_name);
END;
CREATE TRIGGER products_ad AFTER DELETE ON products BEGIN
  INSERT INTO product_search(product_search, rowid, product_name) VALUES ('delete', old.product_id, old.product_name);
END;
CREATE TRIGGER products_au AFTER UPDATE OF product_name ON products BEGIN
  INSERT INTO product_search(product_search, rowid, product_name) VALUES ('delete', old.product_id, old.product_name);
  INSERT INTO product_search(rowid, product_name) VALUES (new.product_id, new.product_name);
END;
