CREATE OR REPLACE FUNCTION public.record_purchase(_item_id uuid, _qty numeric, _cost numeric, _vendor text, _date date, _notes text)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public' AS $$
DECLARE _cat text; _name text; _by text; _tx uuid; _oldqty numeric; _oldcost numeric;
BEGIN
IF auth.uid() IS NULL OR NOT public.is_team_member(auth.uid()) THEN RAISE EXCEPTION 'Not signed in as a team member'; END IF;
IF _qty IS NULL OR _qty <= 0 THEN RAISE EXCEPTION 'Quantity must be more than 0'; END IF;
IF _cost IS NULL OR _cost < 0 THEN RAISE EXCEPTION 'Cost cannot be negative'; END IF;
SELECT category, name, quantity, unit_cost INTO _cat, _name, _oldqty, _oldcost FROM inventory_items WHERE id = _item_id FOR UPDATE;
IF _name IS NULL THEN RAISE EXCEPTION 'Item not found'; END IF;
SELECT coalesce(full_name,email) INTO _by FROM profiles WHERE id = auth.uid();
INSERT INTO inventory_movements(item_id, change, reason) VALUES (_item_id,_qty,'Purchased' || coalesce(' from ' || nullif(_vendor,''),''));
UPDATE inventory_items SET unit_cost = (greatest(_oldqty,0) * _oldcost + _cost) / (greatest(_oldqty,0) + _qty) WHERE id = _item_id;
INSERT INTO transactions(tx_date,kind,category,amount,description,counterparty,handled_by,inventory_item_id) VALUES(coalesce(_date,current_date),'expense', CASE WHEN _cat = 'Capital assets' THEN 'Capital equipment' ELSE _cat END,_cost,left(_qty || ' × ' || _name || coalesce(' — ' || nullif(_notes,''),''),300),nullif(_vendor,''),_by,_item_id) RETURNING id INTO _tx;
RETURN _tx;
END; $$;