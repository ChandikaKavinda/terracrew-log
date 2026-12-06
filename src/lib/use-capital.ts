import { useQuery } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";
import { useMe } from "@/lib/use-me";
import { capitalInvestment } from "@/lib/agronomy";

export function useCapitalInvestment() {
  const { data: me } = useMe();
  const { data: items = [] } = useQuery({
    queryKey: ["capital-assets"],
    queryFn: async () => {
      const { data, error } = await supabase.from("inventory_items").select("id, quantity, unit_cost").eq("category", "Capital assets");
      if (error) throw error;
      return data ?? [];
    },
  });
  const { data: tx = [] } = useQuery({
    queryKey: ["transactions"], enabled: !!me?.isOwner,
    queryFn: async () => {
      const { data, error } = await supabase.from("transactions").select("*").order("tx_date", { ascending: false });
      if (error) throw error;
      return data ?? [];
    },
  });
  return capitalInvestment(items, tx);
}