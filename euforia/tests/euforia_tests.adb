with Ada.Exceptions;
with Ada.Text_IO;
with Euforia.Logic;
with Euforia.RNG;

procedure Euforia_Tests is
   use Euforia.Logic;
   package RNG renames Euforia.RNG;

   Test_Failure : exception;
   Failed       : Natural := 0;

   type Test_Procedure is access procedure;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Test_Failure with Message;
      end if;
   end Check;

   procedure Check_Eq
     (Actual   : Long_Integer;
      Expected : Long_Integer;
      Message  : String)
   is
   begin
      if Actual /= Expected then
         raise Test_Failure with
           Message & ": expected" & Long_Integer'Image (Expected)
           & ", got" & Long_Integer'Image (Actual);
      end if;
   end Check_Eq;

   procedure Run_Test (Name : String; Proc : Test_Procedure) is
   begin
      Proc.all;
      Ada.Text_IO.Put_Line ("OK   " & Name);
   exception
      when E : Test_Failure =>
         Failed := Failed + 1;
         Ada.Text_IO.Put_Line
           ("FAIL " & Name & ": " & Ada.Exceptions.Exception_Message (E));
      when E : others =>
         Failed := Failed + 1;
         Ada.Text_IO.Put_Line
           ("FAIL " & Name & ": " & Ada.Exceptions.Exception_Information (E));
   end Run_Test;

   procedure Reset_State
     (State    : out Game_State;
      Seed     : Long_Integer := 12_345;
      Money    : Long_Integer := 10_000;
      Gold     : Long_Integer := 0;
      Land     : Long_Integer := 100;
      Grain    : Long_Integer := 1_000;
      Peasants : Long_Integer := 100;
      Guards   : Long_Integer := 100)
   is
   begin
      Initialize (State, Seed);
      State.Money := Money;
      State.Gold := Gold;
      State.Land := Land;
      State.Grain := Grain;
      State.Peasants := Peasants;
      State.Guards := Guards;
   end Reset_State;

   procedure Test_RNG_Determinism is
      Gen      : RNG.Generator;
      Value    : Long_Integer;
      Flag     : Boolean;
      Expected : constant array (1 .. 10) of Long_Integer :=
        [9, 83, 94, 3, 1, 5, 76, 58, 91, 78];
   begin
      Check (RNG.Is_Valid_Seed (1), "seed 1 must be valid");
      Check (RNG.Is_Valid_Seed (RNG.Modulus - 1), "max seed must be valid");
      Check (not RNG.Is_Valid_Seed (0), "seed 0 must be invalid");
      Check (not RNG.Is_Valid_Seed (RNG.Modulus), "modulus seed invalid");

      RNG.Reset (Gen, 12_345);
      for Index in Expected'Range loop
         RNG.Draw (Gen, 100, Value);
         Check_Eq (Value, Expected (Index), "Draw(100) sequence");
      end loop;

      RNG.Reset (Gen, 12_345);
      RNG.Draw (Gen, 0, Value);
      Check_Eq (Value, 0, "Draw(0) must return zero");
      RNG.Draw (Gen, 100, Value);
      Check_Eq (Value, 9, "Draw(0) must not advance the generator");

      RNG.Reset (Gen, 12_345);
      RNG.Draw_Range (Gen, 10, 99, Value);
      Check_Eq (Value, 18, "Draw_Range(10, 99)");

      RNG.Reset (Gen, 1);
      RNG.Chance (Gen, 10, Flag);
      Check (Flag, "seed 1 first draw is below 10");

      RNG.Reset (Gen, 1);
      RNG.Chance (Gen, 0, Flag);
      Check (not Flag, "Chance(0) must be false");
   end Test_RNG_Determinism;

   procedure Test_Initial_State_And_Prices is
      State    : Game_State;
      Expected : constant Price_Array :=
        [Gold_Good     => 790,
         Land_Good     => 232,
         Grain_Good    => 11,
         Peasants_Good => 37,
         Guards_Good   => 75];
   begin
      Initialize (State);
      Check (Invariant (State), "initial state invariant");
      Check_Eq (State.Year, 1, "initial year");
      Check_Eq (State.Years_Played, 0, "initial years played");
      Check_Eq (State.Money, 10_000, "initial money");
      Check_Eq (State.Gold, 0, "initial gold");
      Check_Eq (State.Land, 100, "initial land");
      Check_Eq (State.Grain, 1_000, "initial grain");
      Check_Eq (State.Peasants, 100, "initial peasants");
      Check_Eq (State.Guards, 100, "initial guards");
      Check (not State.Married, "initially unmarried");
      Check_Eq (State.Temples_Built, 0, "initial temples");
      Check_Eq (State.Temple_Fund, 0, "initial temple fund");
      Check_Eq (State.Caravan_Counter, 0, "initial caravan counter");
      Check (State.Ending = In_Progress, "initial ending");
      Check (State.Allocation_Stage = Allocation_Idle, "initial stage");
      Check_Eq (State.Random.Seed, 12_345, "initial RNG seed");
      for Good in Good_Kind loop
         Check_Eq (State.Prices (Good), Base_Prices (Good), "base price");
      end loop;

      Generate_Prices (State);
      Check (Invariant (State), "price generation invariant");
      for Good in Good_Kind loop
         Check_Eq (State.Prices (Good), Expected (Good), "generated price");
         Check
           (State.Prices (Good) >= Minimum_Prices (Good)
              and then State.Prices (Good) <= Maximum_Prices (Good),
            "generated price range");
      end loop;
   end Test_Initial_State_And_Prices;

   procedure Test_Exchange is
      State      : Game_State;
      Start_Seed : Long_Integer;
   begin
      Initialize (State);
      Generate_Prices (State);
      Start_Seed := State.Random.Seed;

      Check (Can_Buy (State, Gold_Good, 12), "can buy 12 gold");
      Check (not Can_Buy (State, Gold_Good, 13), "cannot afford 13 gold");
      Check (Can_Buy (State, Gold_Good, 0), "can buy zero");
      Check (not Can_Buy (State, Gold_Good, -1), "negative buy rejected");
      Check
        (not Can_Buy (State, Gold_Good, 1_000_000_000),
         "huge quantity rejected without overflow");

      Buy (State, Gold_Good, 10);
      Check_Eq (State.Money, 2_100, "money after buying gold");
      Check_Eq (State.Gold, 10, "gold after purchase");
      Buy (State, Gold_Good, 0);
      Check_Eq (State.Money, 2_100, "zero buy keeps money");
      Check_Eq (State.Gold, 10, "zero buy keeps gold");

      Check (Can_Sell (State, Gold_Good, 10), "can sell owned gold");
      Check (not Can_Sell (State, Gold_Good, 11), "cannot sell excess gold");
      Sell (State, Gold_Good, 5);
      Check_Eq (State.Gold, 5, "gold after partial sale");
      Check_Eq (State.Money, 6_050, "money after partial sale");
      Sell (State, Gold_Good, 5);
      Check_Eq (State.Gold, 0, "gold after full sale");
      Check_Eq (State.Money, 10_000, "money after full sale");
      Sell (State, Gold_Good, 0);
      Check_Eq (State.Money, 10_000, "zero sell keeps money");
      Check_Eq (State.Random.Seed, Start_Seed, "trades consume no RNG");

      Reset_State (State, Money => Max_Resource, Land => Max_Resource - 5);
      State.Prices (Land_Good) := 200;
      Check (Can_Buy (State, Land_Good, 5), "buy up to resource cap");
      Buy (State, Land_Good, 5);
      Check_Eq (State.Land, Max_Resource, "land reaches cap");
      Check_Eq (State.Money, Max_Resource - 1_000, "money after land buy");
      Check (not Can_Buy (State, Land_Good, 1), "cannot exceed cap");
   end Test_Exchange;

   procedure Test_Grain_Allocation is
      State   : Game_State;
      Success : Boolean;
   begin
      Reset_State (State);
      Check_Eq (Food_Requirement (State), 600, "food requirement");
      Check_Eq (Seed_Requirement (State), 100, "seed requirement");

      Begin_Allocation (State);
      Check (State.Allocation_Stage = Allocation_Choosing, "choosing stage");
      Auto_Allocate_Grain (State, Success);
      Check (Success, "auto allocation succeeds");
      Check (State.Allocation_Stage = Allocation_Ready, "ready stage");
      Check_Eq (State.Food_Allocated, 600, "auto food");
      Check_Eq (State.Seed_Allocated, 100, "auto seed");
      Check_Eq (State.Grain, 300, "grain after auto allocation");

      Reset_State (State, Grain => 700);
      Begin_Allocation (State);
      Auto_Allocate_Grain (State, Success);
      Check (Success, "exact auto allocation succeeds");
      Check_Eq (State.Grain, 0, "exact auto leaves zero grain");

      Reset_State (State, Grain => 699);
      Begin_Allocation (State);
      Auto_Allocate_Grain (State, Success);
      Check (not Success, "insufficient auto allocation fails");
      Check (State.Allocation_Stage = Allocation_Food, "forced manual food");
      Check_Eq (State.Grain, 699, "failed auto keeps grain");
      Allocate_Food (State, 400);
      Check (State.Allocation_Stage = Allocation_Seed, "seed stage");
      Check_Eq (State.Grain, 299, "grain after manual food");
      Allocate_Seed (State, 299);
      Check (State.Allocation_Stage = Allocation_Ready, "manual ready");
      Check_Eq (State.Grain, 0, "grain after manual seed");
      Check_Eq (State.Seed_Allocated, 299, "manual seed amount");

      Reset_State (State);
      Begin_Allocation (State);
      Choose_Manual_Allocation (State);
      Check (State.Allocation_Stage = Allocation_Food, "manual food");
      Allocate_Food (State, 0);
      Check_Eq (State.Grain, 1_000, "zero food allowed");
      Allocate_Seed (State, 50);
      Check_Eq (State.Seed_Allocated, 50, "manual seed fifty");

      Reset_State (State, Peasants => 250);
      Check_Eq (Seed_Requirement (State), 100, "seed limited by land");
   end Test_Grain_Allocation;

   procedure Test_Feeding_Boundaries is
      State  : Game_State;
      Status : Feeding_Status;
      Seed   : Long_Integer;
   begin
      Reset_State (State);
      State.Food_Allocated := 600;
      Seed := State.Random.Seed;
      Resolve_Feeding (State, Status);
      Check (Status = Feeding_Satisfied, "full feeding satisfied");
      Check_Eq (State.Random.Seed, Seed, "full feeding consumes no RNG");
      Check (State.Ending = In_Progress, "satisfied kingdom continues");

      Reset_State (State);
      State.Food_Allocated := 599;
      Seed := State.Random.Seed;
      Resolve_Feeding (State, Status);
      Check (Status = Feeding_Warning, "just below full is warning");
      Check_Eq (State.Random.Seed, Seed, "warning consumes no RNG");

      Reset_State (State);
      State.Food_Allocated := 420;
      Resolve_Feeding (State, Status);
      Check (Status = Feeding_Warning, "70 percent is warning");

      Reset_State (State);
      State.Year := 3;
      State.Food_Allocated := 239;
      Seed := State.Random.Seed;
      Resolve_Feeding (State, Status);
      Check (Status = Feeding_Revolution, "below 40 percent revolution");
      Check (State.Ending = Revolution, "guaranteed revolution ending");
      Check_Eq (State.Years_Played, 3, "revolution records year");
      Check_Eq (State.Random.Seed, Seed, "guaranteed revolution no draw");

      Reset_State (State, Seed => 12_345);
      State.Food_Allocated := 240;
      Resolve_Feeding (State, Status);
      Check (Status = Feeding_Revolution, "seed 12345 revolt at 40 percent");
      Check (State.Ending = Revolution, "probabilistic revolution ending");

      Reset_State (State, Seed => 76_664);
      State.Food_Allocated := 240;
      Resolve_Feeding (State, Status);
      Check (Status = Feeding_Unrest_Survived, "seed 76664 survives 40%");
      Check (State.Ending = In_Progress, "survived unrest continues");

      Reset_State (State, Seed => 39_610);
      State.Food_Allocated := 419;
      Resolve_Feeding (State, Status);
      Check (Status = Feeding_Unrest_Survived, "seed 39610 survives 69.8%");
      Check (State.Ending = In_Progress, "upper band survives");

      Reset_State (State);
      State.Peasants := 0;
      State.Guards := 0;
      State.Food_Allocated := 0;
      Seed := State.Random.Seed;
      Resolve_Feeding (State, Status);
      Check (Status = Feeding_Satisfied, "zero population satisfied");
      Check_Eq (State.Random.Seed, Seed, "zero population no draw");
   end Test_Feeding_Boundaries;

   procedure Test_Economy_Cases is
      State  : Game_State;
      Result : Economy_Result;
   begin
      Reset_State (State, Seed => 12_345, Grain => 300);
      State.Allocation_Stage := Allocation_Ready;
      State.Food_Allocated := 600;
      State.Seed_Allocated := 100;
      Run_Economy (State, Result);
      Check (Result = Year_Finished, "baseline year finishes");
      Check (State.Ending = In_Progress, "baseline no revolution");
      Check (State.Allocation_Stage = Allocation_Idle, "economy resets stage");
      Check_Eq (State.Grain, 600, "baseline harvest grain");
      Check_Eq (State.Peasants, 115, "baseline births");
      Check_Eq (State.Money, 8_990, "baseline salary");
      Check_Eq (State.Guards, 100, "baseline guards");
      Check_Eq (State.Last_Harvest_Category, 0, "baseline harvest category");
      Check_Eq (State.Last_Harvest_Yield, 3, "baseline harvest yield");
      Check_Eq (State.Last_Harvest_Amount, 300, "baseline harvest amount");
      Check_Eq (State.Last_Rats, 0, "baseline no rats");
      Check_Eq (State.Last_Births, 15, "baseline births field");
      Check_Eq (State.Last_Flight, 0, "baseline no flight");
      Check_Eq (State.Last_Salary, 1_010, "baseline salary field");
      Check (not State.Last_Guard_Desertion, "baseline no desertion");
      Check_Eq (State.Last_Gold_Theft, 0, "baseline no gold theft");
      Check_Eq (State.Last_Year_Vizier_Theft, 0, "baseline no vizier theft");
      Check_Eq (State.Random.Seed, 24_794_531, "baseline final seed");

      Reset_State
        (State,
         Seed     => 12_345,
         Money    => 5_000,
         Gold     => 100,
         Grain    => 1_000,
         Peasants => 120);
      State.Allocation_Stage := Allocation_Ready;
      State.Food_Allocated := 660;
      State.Seed_Allocated := 100;
      Run_Economy (State, Result);
      Check (Result = Year_Finished, "alt year finishes");
      Check_Eq (State.Grain, 1_300, "alt harvest grain");
      Check_Eq (State.Peasants, 108, "alt flight and births");
      Check_Eq (State.Last_Flight, 18, "alt flight count");
      Check_Eq (State.Last_Births, 6, "alt births count");
      Check_Eq (State.Money, 3_990, "alt salary");
      Check_Eq (State.Gold, 99, "alt gold theft");
      Check_Eq (State.Last_Gold_Theft, 1, "alt gold theft field");
      Check_Eq (State.Last_Year_Vizier_Theft, 0, "alt no vizier theft");
      Check_Eq (State.Random.Seed, 1_644_515_420, "alt final seed");

      Reset_State (State, Seed => 1, Grain => 1_000);
      State.Allocation_Stage := Allocation_Ready;
      State.Food_Allocated := 600;
      State.Seed_Allocated := 100;
      Run_Economy (State, Result);
      Check (Result = Year_Finished, "rats year finishes");
      Check_Eq (State.Grain, 1_105, "rats subtract from grain");
      Check_Eq (State.Last_Rats, 195, "rats loss field");
      Check_Eq (State.Peasants, 110, "rats case births");
      Check_Eq (State.Money, 8_990, "rats case salary");
      Check_Eq (State.Last_Births, 10, "rats case births field");

      Reset_State (State, Seed => 12_345, Money => 500, Gold => 100);
      State.Allocation_Stage := Allocation_Ready;
      State.Food_Allocated := 600;
      State.Seed_Allocated := 100;
      Run_Economy (State, Result);
      Check (Result = Year_Finished, "desertion year finishes");
      Check (State.Last_Guard_Desertion, "desertion branch occurred");
      Check_Eq (State.Last_Deserted, 6, "deserted guards");
      Check_Eq (State.Guards, 94, "remaining guards");
      Check_Eq (State.Last_Salary, 500, "salary capped to treasury");
      Check_Eq (State.Money, 0, "treasury drained");
      Check_Eq (State.Gold, 99, "gold theft after salary");
      Check_Eq (State.Last_Gold_Theft, 1, "gold theft amount");
      Check_Eq (State.Last_Year_Vizier_Theft, 0, "no vizier theft at zero money");
      Check_Eq (State.Random.Seed, 109_854_999, "desertion final seed");

      Reset_State (State, Seed => 11, Grain => 300);
      State.Allocation_Stage := Allocation_Ready;
      State.Food_Allocated := 600;
      State.Seed_Allocated := 100;
      State.Pending_Vizier_Theft := True;
      State.Pending_Vizier_Total := 500;
      Run_Economy (State, Result);
      Check (Result = Year_Finished, "vizier theft year finishes");
      Check_Eq (State.Money, 7_103, "vizier theft deducted");
      Check_Eq (State.Last_Year_Vizier_Theft, 1_887, "vizier theft report");
      Check (State.Pending_Vizier_Theft, "pending theft flag active");
      Check_Eq (State.Pending_Vizier_Total, 2_387, "pending theft accumulates");
      Check_Eq (State.Peasants, 109, "vizier theft births");
      Check_Eq (State.Random.Seed, 1_847_779_995, "vizier theft final seed");

      Reset_State (State, Grain => 1_000);
      State.Allocation_Stage := Allocation_Ready;
      State.Food_Allocated := 100;
      State.Seed_Allocated := 100;
      Run_Economy (State, Result);
      Check (Result = Revolution_Occurred, "economy revolution result");
      Check (State.Ending = Revolution, "economy revolution ending");
      Check_Eq (State.Years_Played, 1, "economy revolution year");
      Check (State.Allocation_Stage = Allocation_Idle, "revolution resets stage");
      Check_Eq (State.Grain, 1_000, "revolution skips harvest");
      Check_Eq (State.Random.Seed, 12_345, "guaranteed revolution no draw");
   end Test_Economy_Cases;

   procedure Test_Vizier_Recovery is
      State     : Game_State;
      Caught    : Boolean;
      Recovered : Long_Integer;
      Start     : Long_Integer;
   begin
      Reset_State (State);
      State.Pending_Vizier_Theft := True;
      State.Pending_Vizier_Total := 1_000;
      Resolve_Vizier_Recovery (State, Caught, Recovered);
      Check (Caught, "pending theft caught");
      Check_Eq (Recovered, 910, "recovered amount");
      Check_Eq (State.Money, 10_910, "money after recovery");
      Check (not State.Pending_Vizier_Theft, "pending flag cleared");
      Check_Eq (State.Pending_Vizier_Total, 0, "pending total cleared");
      Check_Eq (State.Random.Seed, 1_790_989_824, "recovery seed");

      Reset_State (State);
      Start := State.Random.Seed;
      Resolve_Vizier_Recovery (State, Caught, Recovered);
      Check (not Caught, "no pending theft not caught");
      Check_Eq (Recovered, 0, "no recovery amount");
      Check_Eq (State.Random.Seed, Start, "no pending theft no draw");

      Reset_State (State, Seed => 19_166);
      State.Pending_Vizier_Theft := True;
      State.Pending_Vizier_Total := 1_000;
      Resolve_Vizier_Recovery (State, Caught, Recovered);
      Check (not Caught, "seed 19166 theft not caught");
      Check_Eq (Recovered, 0, "not caught no recovery");
      Check (State.Pending_Vizier_Theft, "pending flag remains");
      Check_Eq (State.Pending_Vizier_Total, 1_000, "pending total remains");
   end Test_Vizier_Recovery;

   procedure Test_Caravan is
      State       : Game_State;
      Blocked     : Boolean;
      Offered     : Boolean;
      Attacked    : Boolean;
      Full_Loss   : Boolean;
      Payout      : Long_Integer;
      Amount      : Long_Integer;
      Start_Seed  : Long_Integer;
   begin
      Reset_State (State);
      Check_Trade_Blockade (State, Blocked);
      Check (Blocked, "seed 12345 trade blocked");

      Reset_State (State, Seed => 39_610);
      Check_Trade_Blockade (State, Blocked);
      Check (not Blocked, "seed 39610 trade open");

      Reset_State (State);
      State.Caravan_Counter := 5;
      State.Caravan_Investment := 1_000;
      Start_Seed := State.Random.Seed;
      Process_Caravan_Return (State, Payout);
      Check_Eq (Payout, 6_000, "caravan return payout");
      Check_Eq (State.Money, 16_000, "caravan return adds money");
      Check_Eq (State.Caravan_Counter, 0, "caravan counter resets");
      Check_Eq (State.Caravan_Investment, 0, "caravan investment resets");
      Check_Eq (State.Random.Seed, Start_Seed, "caravan return no draw");

      State.Caravan_Counter := 2;
      State.Caravan_Investment := 1_000;
      Process_Caravan_Return (State, Payout);
      Check_Eq (Payout, 0, "early return pays nothing");
      Check_Eq (State.Caravan_Counter, 2, "early return keeps counter");

      Reset_State (State);
      Offer_Caravan (State, Offered);
      Check (Offered, "seed 12345 caravan offered");
      Reset_State (State, Seed => 39_610);
      Offer_Caravan (State, Offered);
      Check (not Offered, "seed 39610 no caravan offer");
      Reset_State (State, Seed => 1);
      Offer_Caravan (State, Offered);
      Check (Offered, "seed 1 caravan offered");
      Reset_State (State);
      State.Caravan_Counter := 2;
      Start_Seed := State.Random.Seed;
      Offer_Caravan (State, Offered);
      Check (not Offered, "active caravan blocks offer");
      Check_Eq (State.Random.Seed, Start_Seed, "blocked offer no draw");

      Reset_State (State);
      Send_Caravan (State, 2_500);
      Check_Eq (State.Money, 7_500, "sending caravan deducts money");
      Check_Eq (State.Caravan_Investment, 2_500, "caravan investment stored");
      Check_Eq (State.Caravan_Counter, 1, "caravan counter starts at one");

      Reset_State (State, Seed => 1);
      State.Caravan_Counter := 2;
      State.Caravan_Investment := 1_000;
      Bandit_Raid (State, Attacked, Full_Loss, Amount);
      Check (Attacked, "seed 1 bandit attack");
      Check (not Full_Loss, "seed 1 partial robbery");
      Check_Eq (Amount, 300, "partial robbery amount");
      Check_Eq (State.Caravan_Investment, 700, "remaining investment");
      Check_Eq (State.Caravan_Counter, 2, "partial robbery keeps counter");
      Check_Eq (State.Random.Seed, 1_622_650_073, "partial robbery seed");

      Reset_State (State, Seed => 23);
      State.Caravan_Counter := 2;
      State.Caravan_Investment := 1_000;
      Bandit_Raid (State, Attacked, Full_Loss, Amount);
      Check (Attacked, "seed 23 bandit attack");
      Check (Full_Loss, "seed 23 full caravan loss");
      Check_Eq (Amount, 1_000, "full loss amount");
      Check_Eq (State.Caravan_Investment, 0, "full loss resets investment");
      Check_Eq (State.Caravan_Counter, 0, "full loss resets counter");
      Check_Eq (State.Random.Seed, 54_479_786, "full loss seed");

      Reset_State (State, Seed => 39_610);
      State.Caravan_Counter := 2;
      State.Caravan_Investment := 1_000;
      Bandit_Raid (State, Attacked, Full_Loss, Amount);
      Check (not Attacked, "seed 39610 no bandit attack");
      Check (not Full_Loss, "no attack no full loss");
      Check_Eq (Amount, 0, "no attack zero amount");
      Check_Eq (State.Caravan_Investment, 1_000, "no attack keeps investment");

      Reset_State (State);
      State.Caravan_Counter := 0;
      Start_Seed := State.Random.Seed;
      Advance_Caravan (State);
      Check_Eq (State.Caravan_Counter, 0, "zero caravan counter stays zero");
      Check_Eq (State.Random.Seed, Start_Seed, "advance uses no RNG");
      State.Caravan_Counter := 1;
      Advance_Caravan (State);
      Check_Eq (State.Caravan_Counter, 2, "advance one to two");
      Advance_Caravan (State);
      Check_Eq (State.Caravan_Counter, 3, "advance two to three");
      Advance_Caravan (State);
      Check_Eq (State.Caravan_Counter, 4, "advance three to four");
      Advance_Caravan (State);
      Check_Eq (State.Caravan_Counter, 5, "advance four to five");
   end Test_Caravan;

   procedure Test_Temple_Donations is
      State     : Game_State;
      Level     : Temple_Donation_Level;
      Requested : Boolean;
      Built     : Long_Integer;
      Start     : Long_Integer;
   begin
      Check
        (Donation_Level (0, 0) = Donation_Up_To_1,
         "zero money zero donation is up to 1%");
      Check
        (Donation_Level (10_000, 0) = Donation_Up_To_1,
         "zero donation is up to 1%");
      Check
        (Donation_Level (10_000, 100) = Donation_Up_To_1,
         "1 percent boundary");
      Check
        (Donation_Level (10_000, 101) = Donation_Up_To_10,
         "above 1 percent");
      Check
        (Donation_Level (10_000, 1_000) = Donation_Up_To_10,
         "10 percent boundary");
      Check
        (Donation_Level (10_000, 1_001) = Donation_Up_To_20,
         "above 10 percent");
      Check
        (Donation_Level (10_000, 2_000) = Donation_Up_To_20,
         "20 percent boundary");
      Check
        (Donation_Level (10_000, 2_001) = Donation_Up_To_30,
         "above 20 percent");
      Check
        (Donation_Level (10_000, 3_000) = Donation_Up_To_30,
         "30 percent boundary");
      Check
        (Donation_Level (10_000, 3_001) = Donation_Up_To_50,
         "above 30 percent");
      Check
        (Donation_Level (10_000, 5_000) = Donation_Up_To_50,
         "50 percent boundary");
      Check
        (Donation_Level (10_000, 5_001) = Donation_Above_50,
         "above 50 percent");

      Reset_State (State, Seed => 1);
      Check_Temple_Request (State, Requested);
      Check (Requested, "seed 1 temple request");
      Reset_State (State, Seed => 39_610);
      Check_Temple_Request (State, Requested);
      Check (not Requested, "seed 39610 no temple request");

      Reset_State (State);
      State.Temple_Fund := 99_900;
      Start := State.Random.Seed;
      Donate_To_Temple (State, 200, Level, Built);
      Check (Level = Donation_Up_To_10, "donation level 2 percent");
      Check_Eq (Built, 1, "temple built at threshold");
      Check_Eq (State.Temples_Built, 1, "temple count");
      Check_Eq (State.Temple_Fund, 100, "temple fund remainder");
      Check_Eq (State.Money, 9_800, "donation deducted");
      Check_Eq (State.Random.Seed, Start, "donation consumes no RNG");

      Donate_To_Temple (State, 500, Level, Built);
      Check (Level = Donation_Up_To_10, "second donation level");
      Check_Eq (Built, 0, "no temple below threshold");
      Check_Eq (State.Temples_Built, 1, "temple count unchanged");
      Check_Eq (State.Temple_Fund, 600, "temple fund accumulates");
      Check_Eq (State.Money, 9_300, "second donation deducted");
   end Test_Temple_Donations;

   procedure Test_War is
      State    : Game_State;
      War      : War_Context;
      Outcome  : War_Outcome;
      Attacked : Boolean;
      Offered  : Boolean;
      Mobilized : Long_Integer;
   begin
      Reset_State (State);
      Check_Guard_War (State, Attacked, Offered);
      Check (not Attacked and Offered, "seed 12345 guards 100 offers war");

      Reset_State (State, Seed => 65_165, Guards => 50);
      Check_Guard_War (State, Attacked, Offered);
      Check (Attacked and not Offered, "seed 65165 guards 50 attacked");

      Reset_State (State);
      State.Guards := 50;
      Check_Guard_War (State, Attacked, Offered);
      Check (not Attacked and not Offered, "seed 12345 guards 50 quiet");

      Reset_State (State, Seed => 1, Guards => 0);
      Check_Guard_War (State, Attacked, Offered);
      Check (not Attacked and not Offered, "guards 0 and roll 0 quiet");

      Reset_State (State, Seed => 39_610, Guards => 0);
      Check_Guard_War (State, Attacked, Offered);
      Check (Attacked and not Offered, "guards 0 and roll 31 attacked");

      Reset_State (State);
      State.Pending_Marriage_War := True;
      Check_Pending_Marriage_War (State, Attacked);
      Check (Attacked, "pending marriage war attacks");
      Check (not State.Pending_Marriage_War, "pending flag cleared");
      Check_Pending_Marriage_War (State, Attacked);
      Check (not Attacked, "no pending marriage war");

      Reset_State (State, Guards => 50);
      Begin_War (State, War);
      Check (War.Active, "war context active");
      Check_Eq (War.Enemy, 28, "deterministic enemy strength");
      Check_Eq (War.Estimate, 33, "optimal estimate draw");
      Check_Eq (War.Your_Men, 50, "initial war strength");
      Check_Eq (State.Random.Seed, 1_790_989_824, "war begin seed");

      Mobilize_Peasants (State, War, True, Mobilized);
      Check_Eq (Mobilized, 97, "mobilized peasants");
      Check_Eq (War.Your_Men, 147, "mobilized strength added");
      Check_Eq (State.Peasants, 100, "mobilization keeps peasants");
      Check_Eq (State.Random.Seed, 2_035_175_616, "mobilize seed");

      Reset_State (State);
      War := (Active => True, Enemy => 10, Estimate => 10, Your_Men => 100);
      Mobilize_Peasants (State, War, False, Mobilized);
      Check_Eq (Mobilized, 0, "refusing mobilization");
      Check_Eq (War.Your_Men, 100, "refusal keeps strength");

      Reset_State (State);
      War := (Active => True, Enemy => 10, Estimate => 10, Your_Men => 100);
      Hire_Mercenaries (State, War, 10);
      Check_Eq (State.Money, 9_000, "mercenary cost");
      Check_Eq (War.Your_Men, 110, "mercenaries add strength");

      Reset_State (State);
      State.Guards := 0;
      State.Peasants := 0;
      Begin_War (State, War);
      Check (War.Active, "empty war active");
      Check_Eq (War.Enemy, 0, "empty pool enemy zero");
      Check_Eq (War.Estimate, 0, "zero enemy estimate zero");
      Check_Eq (War.Your_Men, 0, "zero guards strength");
      Check_Eq (State.Random.Seed, 12_345, "zero pool consumes no RNG");

      Reset_State (State, Gold => 100, Guards => 50);
      RNG.Reset (State.Random, 12_345);
      War := (Active => True, Enemy => 50, Estimate => 50, Your_Men => 10);
      Resolve_Battle (State, War, Outcome);
      Check (Outcome.Victory, "victory sample");
      Check (not War.Active, "battle clears active");
      Check_Eq (Outcome.Enemy, 50, "outcome enemy");
      Check_Eq (Outcome.Your_Men, 10, "outcome strength");
      Check_Eq (State.Money, 18_500, "victory money");
      Check_Eq (State.Gold, 195, "victory gold");
      Check_Eq (State.Land, 113, "victory land");
      Check_Eq (State.Grain, 1_110, "victory grain");
      Check_Eq (State.Peasants, 114, "victory peasants");
      Check_Eq (State.Guards, 50, "guards do not gain loot");
      Check_Eq (Outcome.Changes (Money_Item), 8_500, "victory money change");
      Check_Eq (Outcome.Changes (Guards_Item), 0, "victory guard change");
      Check_Eq (State.Random.Seed, 109_854_999, "victory seed");

      Reset_State (State, Gold => 100, Guards => 50);
      RNG.Reset (State.Random, 12_345);
      War := (Active => True, Enemy => 100, Estimate => 100, Your_Men => 1);
      Resolve_Battle (State, War, Outcome);
      Check (not Outcome.Victory, "defeat sample");
      Check_Eq (State.Money, 1_500, "defeat money");
      Check_Eq (State.Gold, 5, "defeat gold");
      Check_Eq (State.Land, 87, "defeat land");
      Check_Eq (State.Grain, 890, "defeat grain");
      Check_Eq (State.Peasants, 86, "defeat peasants");
      Check_Eq (State.Guards, 11, "defeat guards");
      Check_Eq (Outcome.Changes (Money_Item), -8_500, "defeat money change");
      Check_Eq (Outcome.Changes (Guards_Item), -39, "defeat guard change");
      Check_Eq (State.Random.Seed, 1_644_515_420, "defeat seed");

      Reset_State (State, Gold => 100, Guards => 50);
      RNG.Reset (State.Random, 12_345);
      War := (Active => True, Enemy => 0, Estimate => 0, Your_Men => 0);
      Resolve_Battle (State, War, Outcome);
      Check (Outcome.Victory, "zero total battle victory");
      Check_Eq (State.Money, 11_800, "zero battle money");
      Check_Eq (State.Gold, 185, "zero battle gold");
      Check_Eq (State.Land, 195, "zero battle land");
      Check_Eq (State.Grain, 1_130, "zero battle grain");
      Check_Eq (State.Peasants, 111, "zero battle peasants");
      Check_Eq (State.Guards, 50, "zero battle guards");
      Check_Eq (State.Random.Seed, 24_794_531, "zero battle seed");
   end Test_War;

   procedure Test_Royal_Events is
      State     : Game_State;
      Received  : Boolean;
      Gains     : Resource_Array;
      Born      : Boolean;
      Cost      : Long_Integer;
      Proposed  : Boolean;
      Dowry     : Resource_Array;
      Died      : Boolean;
      Context   : Queen_Request_Context;
      Requested : Boolean;
      Paid      : Long_Integer;
      Money_Cost : Long_Integer;
      Gold_Cost : Long_Integer;
   begin
      Reset_State (State);
      Resolve_Inheritance (State, Received, Gains);
      Check (Received, "seed 12345 inheritance");
      Check_Eq (State.Money, 18_500, "inheritance money");
      Check_Eq (State.Land, 113, "inheritance land");
      Check_Eq (State.Grain, 1_110, "inheritance grain");
      Check_Eq (State.Peasants, 114, "inheritance peasants");
      Check_Eq (State.Guards, 178, "inheritance guards");
      Check_Eq (Gains (Money_Item), 8_500, "inheritance gain field");
      Check_Eq (Gains (Guards_Item), 78, "inheritance guard gain");
      Check_Eq (State.Random.Seed, 1_644_515_420, "inheritance seed");

      Reset_State (State, Seed => 39_610);
      Resolve_Inheritance (State, Received, Gains);
      Check (not Received, "seed 39610 no inheritance");
      Check_Eq (Gains (Money_Item), 0, "no inheritance zeros gains");
      Check_Eq (State.Money, 10_000, "no inheritance keeps money");

      Reset_State (State);
      State.Married := True;
      Resolve_Son_Birth (State, Born, Cost);
      Check (Born, "seed 12345 son born");
      Check_Eq (Cost, 5_300, "son banquet cost");
      Check_Eq (State.Money, 4_700, "money after son banquet");
      Check_Eq (State.Random.Seed, 1_790_989_824, "son birth seed");

      Reset_State (State);
      Resolve_Son_Birth (State, Born, Cost);
      Check (not Born, "unmarried no son");
      Check_Eq (Cost, 0, "unmarried son cost zero");
      Check_Eq (State.Random.Seed, 12_345, "unmarried son no draw");

      Reset_State (State);
      Check_Marriage_Proposal (State, Proposed, Dowry);
      Check (Proposed, "seed 12345 marriage proposal");
      Check_Eq (Dowry (Money_Item), 8_500, "dowry money");
      Check_Eq (Dowry (Land_Item), 13, "dowry land");
      Check_Eq (Dowry (Grain_Item), 110, "dowry grain");
      Check_Eq (Dowry (Peasants_Item), 14, "dowry peasants");
      Check_Eq (Dowry (Guards_Item), 78, "dowry guards");
      Check_Eq (State.Money, 10_000, "proposal keeps money");
      Check_Eq (State.Random.Seed, 1_644_515_420, "proposal seed");

      Accept_Marriage_Proposal (State, Dowry, Cost);
      Check (State.Married, "accepting proposal marries");
      Check_Eq (Cost, 4_300, "wedding cost");
      Check_Eq (State.Money, 14_200, "money after wedding and dowry");
      Check_Eq (State.Land, 113, "land after wedding");
      Check_Eq (State.Grain, 1_110, "grain after wedding");
      Check_Eq (State.Peasants, 114, "peasants after wedding");
      Check_Eq (State.Guards, 178, "guards after wedding");
      Check_Eq (State.Random.Seed, 1_256_127_050, "wedding seed");

      Reset_State (State);
      Check_Marriage_Proposal (State, Proposed, Dowry);
      Check (Proposed, "second proposal for refusal");
      Reject_Marriage_Proposal (State);
      Check (State.Pending_Marriage_War, "refusal sets pending war");
      Check_Eq (State.Money, 10_000, "refusal keeps money");
      Check_Eq (State.Random.Seed, 1_644_515_420, "refusal keeps proposal seed");

      Reset_State (State);
      State.Married := True;
      Check_Queen_Death (State, Died);
      Check (Died, "seed 12345 queen dies");
      Apply_Queen_Funeral (State, Cost);
      Check (not State.Married, "funeral clears marriage");
      Check_Eq (Cost, 5_300, "funeral cost");
      Check_Eq (State.Money, 4_700, "money after funeral");
      Check_Eq (State.Random.Seed, 1_790_989_824, "funeral seed");

      Reset_State (State);
      State.Married := True;
      Check_Queen_Request (State, Context, Requested);
      Check (Requested, "seed 12345 queen request");
      Check (Context.Active and Context.Kind = Dress_Request, "dress request");
      Check (not Context.Cost_Set, "request cost not set yet");
      Set_Queen_Request_Cost (State, Context, Cost);
      Check_Eq (Cost, 2_600, "dress cost");
      Check (Context.Cost_Set, "cost marked set");
      Pay_Queen_Request (State, Context, True, Paid);
      Check_Eq (Paid, 2_600, "dress paid");
      Check_Eq (State.Money, 7_400, "money after dress");
      Check (not Context.Active and not Context.Cost_Set, "context cleared");

      Reset_State (State, Seed => 19_166);
      State.Married := True;
      Check_Queen_Request (State, Context, Requested);
      Check (Requested and Context.Kind = Ball_Request, "ball request");
      Set_Queen_Request_Cost (State, Context, Cost);
      Check_Eq (Cost, 2_800, "ball cost");
      Pay_Queen_Request (State, Context, False, Paid);
      Check_Eq (Paid, 0, "declined ball costs nothing");
      Check_Eq (State.Money, 10_000, "declined ball keeps money");

      Reset_State (State, Seed => 19_167);
      State.Married := True;
      Check_Queen_Request (State, Context, Requested);
      Check (not Requested, "seed 19167 no queen request");
      Check (not Context.Active, "no request context inactive");

      Reset_State (State);
      State.Money := 10_000;
      State.Gold := 100;
      Get_Shaman_Costs (State, Money_Cost, Gold_Cost);
      Check_Eq (Money_Cost, 400, "shaman money cost");
      Check_Eq (Gold_Cost, 50, "shaman gold cost");
      Check_Eq (State.Money, 10_000, "shaman cost does not deduct yet");
      Check_Eq (State.Gold, 100, "shaman gold cost not deducted yet");
      Resolve_Shaman (State, Money_Cost, Gold_Cost, True, Died);
      Check (Died, "seed 12345 shaman treatment fails");
      Check_Eq (State.Money, 9_600, "money after shaman failure");
      Check_Eq (State.Gold, 50, "gold after shaman failure");
      Check (State.Ending = King_Died, "shaman failure kills king");
      Check_Eq (State.Years_Played, 1, "king death records year");
      Check_Eq (State.Random.Seed, 1_790_989_824, "shaman failure seed");

      Reset_State (State, Seed => 1);
      State.Gold := 100;
      Get_Shaman_Costs (State, Money_Cost, Gold_Cost);
      Check_Eq (Money_Cost, 100, "seed 1 shaman cost");
      Resolve_Shaman (State, Money_Cost, Gold_Cost, True, Died);
      Check (not Died, "seed 1 shaman success");
      Check (State.Ending = In_Progress, "successful shaman keeps king");
      Check_Eq (State.Money, 9_900, "money after successful shaman");
      Check_Eq (State.Gold, 50, "gold after successful shaman");
      Check_Eq (State.Random.Seed, 282_475_249, "shaman success seed");

      Reset_State (State, Seed => 23);
      State.Gold := 100;
      Get_Shaman_Costs (State, Money_Cost, Gold_Cost);
      Check_Eq (Money_Cost, 100, "seed 23 shaman cost");
      Resolve_Shaman (State, Money_Cost, Gold_Cost, False, Died);
      Check (not Died, "seed 23 shaman refusal miracle");
      Check_Eq (State.Money, 10_000, "refusal costs no money");
      Check_Eq (State.Gold, 100, "refusal costs no gold");
      Check (State.Ending = In_Progress, "miracle keeps king");
      Check_Eq (State.Random.Seed, 54_479_786, "miracle seed");
   end Test_Royal_Events;

   procedure Test_Illness_And_Ball is
      State    : Game_State;
      Ill      : Boolean;
      Cost     : Long_Integer;
      Needs    : Boolean;
      Money_Cost : Long_Integer;
      Gold_Cost : Long_Integer;
      Died     : Boolean;
   begin
      Reset_State (State);
      State.Year := 5;
      Check_King_Illness (State, Ill);
      Check (Ill, "seed 12345 year 5 illness");
      Get_Healer_Cost (State, Cost);
      Check_Eq (Cost, 2_600, "healer cost");
      Resolve_Healer_Decision (State, True, Cost, Needs);
      Check (not Needs, "treated king recovers for seed 12345");
      Check_Eq (State.Money, 7_400, "healer payment deducted");
      Check (State.Ending = In_Progress, "healed king continues");

      Reset_State (State);
      State.Year := 5;
      Check_King_Illness (State, Ill);
      Get_Healer_Cost (State, Cost);
      Resolve_Healer_Decision (State, False, Cost, Needs);
      Check (not Needs, "declining healer self-recovers here");
      Check_Eq (State.Money, 10_000, "declining healer costs nothing");

      Reset_State (State);
      State.Year := 1;
      Check_King_Illness (State, Ill);
      Check (not Ill, "year 1 seed 12345 healthy");

      Reset_State (State, Seed => 1);
      State.Year := 50;
      Check_King_Illness (State, Ill);
      Check (Ill, "year 50 always ill");

      Reset_State (State, Seed => 12_345);
      State.Gold := 100;
      Get_Shaman_Costs (State, Money_Cost, Gold_Cost);
      Check_Eq (Money_Cost, 400, "illness shaman money cost");
      Check_Eq (Gold_Cost, 50, "illness shaman gold cost");
      Resolve_Shaman (State, Money_Cost, Gold_Cost, False, Died);
      Check (Died, "shaman refusal fails here");
      Check_Eq (State.Money, 10_000, "refusal death keeps money");
      Check_Eq (State.Gold, 100, "refusal death keeps gold");
      Check (State.Ending = King_Died, "refusal death ending");

      Reset_State (State);
      Spend_New_Year_Ball (State, 1_500);
      Check_Eq (State.Money, 8_500, "new year ball cost");
      Spend_New_Year_Ball (State, 0);
      Check_Eq (State.Money, 8_500, "zero ball cost");
      Check_Eq (State.Random.Seed, 12_345, "ball consumes no RNG");
   end Test_Illness_And_Ball;

   procedure Test_Endings_And_Ratings is
      State     : Game_State;
      Parts     : Score_Array;
      Final     : Final_Result;
   begin
      Reset_State (State);
      State.Money := 12_345;
      State.Gold := 7;
      State.Land := 123;
      State.Grain := 4_567;
      State.Peasants := 89;
      State.Guards := 34;
      State.Temples_Built := 2;
      State.Year := 10;
      State.Years_Played := 10;
      Parts := Score_Breakdown (State);
      Check_Eq (Parts (Money_Score), 12, "money score");
      Check_Eq (Parts (Gold_Score), 14, "gold score");
      Check_Eq (Parts (Land_Score), 24, "land score");
      Check_Eq (Parts (Grain_Score), 45, "grain score");
      Check_Eq (Parts (Peasants_Score), 4, "peasants score");
      Check_Eq (Parts (Guards_Score), 3, "guards score");
      Check_Eq (Parts (Temples_Score), 400, "temples score");
      Check_Eq (Parts (Years_Score), 100, "years score");
      Check_Eq (Total_Score (State), 602, "total score");
      Check (Rating_For_State (State) = 4, "rating for custom state");
      Check
        (Rating_Message (4) = "Now something is working.",
         "rating message for band 4");
      Check
        (Rating_Message (9) = "No pity, no mercy, no regret!",
         "rating message for band 9");

      for Score in 0 .. 100 loop
         if Rating_For_Score (Long_Integer (Score)) /= 1 then
            raise Test_Failure with "score band 1 mismatch";
         end if;
      end loop;
      Check (Rating_For_Score (101) = 2, "band 2 lower boundary");
      Check (Rating_For_Score (300) = 2, "band 2 upper boundary");
      Check (Rating_For_Score (301) = 3, "band 3 lower boundary");
      Check (Rating_For_Score (500) = 3, "band 3 upper boundary");
      Check (Rating_For_Score (501) = 4, "band 4 lower boundary");
      Check (Rating_For_Score (1_000) = 4, "band 4 upper boundary");
      Check (Rating_For_Score (1_001) = 5, "band 5 lower boundary");
      Check (Rating_For_Score (3_000) = 5, "band 5 upper boundary");
      Check (Rating_For_Score (3_001) = 6, "band 6 lower boundary");
      Check (Rating_For_Score (5_000) = 6, "band 6 upper boundary");
      Check (Rating_For_Score (5_001) = 7, "band 7 lower boundary");
      Check (Rating_For_Score (10_000) = 7, "band 7 upper boundary");
      Check (Rating_For_Score (10_001) = 8, "band 8 lower boundary");
      Check (Rating_For_Score (100_000) = 8, "band 8 upper boundary");
      Check (Rating_For_Score (100_001) = 9, "band 9 lower boundary");
      Check (Rating_For_Score (1_000_000) = 9, "band 9 high score");

      Reset_State (State);
      State.Year := 50;
      End_Year (State, True);
      Check (State.Ending = Term_Completed, "year 50 completes term");
      Check_Eq (State.Years_Played, 50, "term years played");
      Check_Eq (State.Year, 50, "term keeps year 50");

      Reset_State (State);
      State.Year := 7;
      End_Year (State, False);
      Check (State.Ending = Retired, "voluntary retirement");
      Check_Eq (State.Years_Played, 7, "retirement years");
      Check_Eq (State.Year, 7, "retirement keeps year");

      Reset_State (State);
      State.Year := 7;
      End_Year (State, True);
      Check (State.Ending = In_Progress, "continuing keeps game alive");
      Check_Eq (State.Years_Played, 7, "continuing records completed year");
      Check_Eq (State.Year, 8, "continuing advances year");

      Reset_State (State);
      State.Year := 4;
      End_Game (State, Revolution);
      Check (State.Ending = Revolution, "end game revolution");
      Check_Eq (State.Years_Played, 4, "end game years played");
      Final := Build_Final_Result (State);
      Check (Final.Ending = Revolution, "final result ending");
      Check_Eq (Final.Years_Played, 4, "final result years");
      Check_Eq (Final.Total, 95, "initial state four-year score");
      Check (Final.Band = 1, "initial state four-year band");
      Check_Eq (Final.Breakdown (Years_Score), 40, "final years breakdown");

      State.Ending := Retired;
      Final := Build_Final_Result (State);
      Check (Final.Ending = Retired, "build final result copies ending");
   end Test_Endings_And_Ratings;

begin
   Run_Test ("rng_determinism", Test_RNG_Determinism'Access);
   Run_Test ("initial_state_and_prices", Test_Initial_State_And_Prices'Access);
   Run_Test ("exchange", Test_Exchange'Access);
   Run_Test ("grain_allocation", Test_Grain_Allocation'Access);
   Run_Test ("feeding_boundaries", Test_Feeding_Boundaries'Access);
   Run_Test ("economy_cases", Test_Economy_Cases'Access);
   Run_Test ("vizier_recovery", Test_Vizier_Recovery'Access);
   Run_Test ("caravan", Test_Caravan'Access);
   Run_Test ("temple_donations", Test_Temple_Donations'Access);
   Run_Test ("war", Test_War'Access);
   Run_Test ("royal_events", Test_Royal_Events'Access);
   Run_Test ("illness_and_ball", Test_Illness_And_Ball'Access);
   Run_Test ("endings_and_ratings", Test_Endings_And_Ratings'Access);

   if Failed = 0 then
      Ada.Text_IO.Put_Line ("All 13 Euphoria unit tests passed.");
   else
      Ada.Text_IO.Put_Line
        (Failed'Image & " Euphoria unit tests failed.");
      raise Program_Error;
   end if;
end Euforia_Tests;
