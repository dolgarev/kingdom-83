package body Euforia.Logic with SPARK_Mode => On is
   function Clamp_Add
     (Value  : Long_Integer;
      Amount : Long_Integer) return Long_Integer
   is
   begin
      if Amount >= Max_Resource - Value then
         return Max_Resource;
      else
         return Value + Amount;
      end if;
   end Clamp_Add;

   procedure Initialize
     (State : out Game_State;
      Seed  : Long_Integer := RNG.Initial_Seed)
   is
   begin
      State :=
        (Year                  => 1,
         Years_Played          => 0,
         Money                 => Initial_Money,
         Gold                  => Initial_Gold,
         Land                  => Initial_Land,
         Grain                 => Initial_Grain,
         Peasants              => Initial_Peasants,
         Guards                => Initial_Guards,
         Married               => False,
         Temples_Built         => 0,
         Temple_Fund           => 0,
         Caravan_Counter       => 0,
         Caravan_Investment    => 0,
         Pending_Marriage_War  => False,
         Pending_Vizier_Theft  => False,
         Pending_Vizier_Total  => 0,
         Last_Year_Vizier_Theft => 0,
         Random                => (Seed => Seed),
         Ending                => In_Progress,
         Prices                => Base_Prices);
   end Initialize;

   procedure Generate_Prices (State : in out Game_State) is
      Roll : Long_Integer;
      Base : Long_Integer;
   begin
      for Good in Good_Kind loop
         RNG.Draw (State.Random, 50, Roll);
         Base := Base_Prices (Good);
         State.Prices (Good) :=
           (Base * 75) / 100 + (Roll * Base) / 100;
      end loop;
   end Generate_Prices;

   function Can_Buy
     (State    : Game_State;
      Good     : Good_Kind;
      Quantity : Long_Integer) return Boolean
   is
   begin
      return Quantity >= 0
        and then Quantity <= Max_Resource
        and then State.Prices (Good) > 0
        and then Quantity * State.Prices (Good) <= State.Money
        and then Get_Good (State, Good) + Quantity <= Max_Resource;
   end Can_Buy;

   function Can_Sell
     (State    : Game_State;
      Good     : Good_Kind;
      Quantity : Long_Integer) return Boolean
   is
   begin
      return Quantity >= 0
        and then Quantity <= Max_Resource
        and then Quantity <= Get_Good (State, Good);
   end Can_Sell;

   procedure Buy
     (State    : in out Game_State;
      Good     : Good_Kind;
      Quantity : Long_Integer)
   is
      Cost : constant Long_Integer := Quantity * State.Prices (Good);
   begin
      State.Money := State.Money - Cost;
      case Good is
         when Gold_Good =>
            State.Gold := State.Gold + Quantity;
         when Land_Good =>
            State.Land := State.Land + Quantity;
         when Grain_Good =>
            State.Grain := State.Grain + Quantity;
         when Peasants_Good =>
            State.Peasants := State.Peasants + Quantity;
         when Guards_Good =>
            State.Guards := State.Guards + Quantity;
      end case;
   end Buy;

   procedure Sell
     (State    : in out Game_State;
      Good     : Good_Kind;
      Quantity : Long_Integer)
   is
      Proceeds : constant Long_Integer := Quantity * State.Prices (Good);
   begin
      State.Money := Clamp_Add (State.Money, Proceeds);
      case Good is
         when Gold_Good =>
            State.Gold := State.Gold - Quantity;
         when Land_Good =>
            State.Land := State.Land - Quantity;
         when Grain_Good =>
            State.Grain := State.Grain - Quantity;
         when Peasants_Good =>
            State.Peasants := State.Peasants - Quantity;
         when Guards_Good =>
            State.Guards := State.Guards - Quantity;
      end case;
   end Sell;

   function Score_Breakdown (State : Game_State) return Score_Array is
   begin
      return
        [Money_Score    => State.Money / 1_000,
         Gold_Score     => State.Gold * 2,
         Land_Score     => State.Land / 5,
         Grain_Score    => State.Grain / 100,
         Peasants_Score => State.Peasants / 20,
         Guards_Score   => State.Guards / 10,
         Temples_Score  => State.Temples_Built * Temple_Score,
         Years_Score    => State.Years_Played * 10];
   end Score_Breakdown;

   function Total_Score (State : Game_State) return Long_Integer is
      Parts : constant Score_Array := Score_Breakdown (State);
      Total : Long_Integer := 0;
   begin
      for Part in Score_Component_Kind loop
         Total := Total + Parts (Part);
      end loop;
      return Total;
   end Total_Score;

   function Rating_For_Score (Score : Long_Integer) return Rating_Band is
   begin
      if Score <= 100 then
         return 1;
      elsif Score <= 300 then
         return 2;
      elsif Score <= 500 then
         return 3;
      elsif Score <= 1_000 then
         return 4;
      elsif Score <= 3_000 then
         return 5;
      elsif Score <= 5_000 then
         return 6;
      elsif Score <= 10_000 then
         return 7;
      elsif Score <= 100_000 then
         return 8;
      else
         return 9;
      end if;
   end Rating_For_Score;

   function Rating_For_State (State : Game_State) return Rating_Band is
   begin
      return Rating_For_Score (Total_Score (State));
   end Rating_For_State;

   function Rating_Message (Band : Rating_Band) return String is
   begin
      case Band is
         when 1 =>
            return "Better suited to herding geese than ruling peasants.";
         when 2 =>
            return "A beginner's result; at least you survived.";
         when 3 =>
            return "Something, but not much.";
         when 4 =>
            return "Now something is working.";
         when 5 =>
            return "Not bad, quite good.";
         when 6 =>
            return "You seem to know how to play.";
         when 7 =>
            return "Impressive; a professional performance.";
         when 8 =>
            return "Forgive them, Lord; you certainly delivered.";
         when 9 =>
            return "No pity, no mercy, no regret!";
      end case;
   end Rating_Message;
end Euforia.Logic;
