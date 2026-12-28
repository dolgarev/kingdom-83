with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Text_IO;
with Euforia_1984.Logic;
with Euforia_1984.RNG;

procedure Euforia_1984_Tests is
   use Euforia_1984.Logic;
   package RNG renames Euforia_1984.RNG;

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
     (State      : out Game_State;
      Seed       : Long_Integer := 12_345;
      Population : Long_Integer := 100;
      Land       : Long_Integer := 1_500;
      Grain      : Long_Integer := 5_000;
      Unrest     : Long_Integer := 0)
   is
   begin
      Initialize (State, Seed);
      State.Population := Population;
      State.Land := Land;
      State.Grain := Grain;
      State.Unrest := Unrest;
   end Reset_State;

   procedure Prepare_War
     (State      : out Game_State;
      Seed       : Long_Integer;
      Wage       : Long_Integer;
      Mercenaries : Long_Integer := 10)
   is
   begin
      Reset_State (State);
      State.War_Phase := War_Threat;
      State.War_Eligible := True;
      State.War_Wage := Wage;
      State.War_Result := War_None;
      State.Mercenaries_Hired := Mercenaries;
      State.Population := 100;
      State.Land := 1_500;
      State.Grain := 5_000;
      State.Unrest := 0;
      State.Unrest_Delta := 0;
      State.Labor_Base := 0;
      RNG.Reset (State.Random, Seed);
   end Prepare_War;

   procedure Test_RNG_Determinism is
      Gen      : RNG.Generator;
      Value    : Long_Integer;
      Expected : constant array (1 .. 10) of Long_Integer :=
        [9, 83, 94, 3, 1, 5, 76, 58, 91, 78];
      Unit_Expected : constant array (1 .. 3) of Long_Integer :=
        [96_638, 834_182, 947_915];
   begin
      Check (RNG.Is_Valid_Seed (1), "seed 1 must be valid");
      Check (RNG.Is_Valid_Seed (RNG.Modulus - 1), "max seed must be valid");
      Check (not RNG.Is_Valid_Seed (0), "seed 0 invalid");
      Check (not RNG.Is_Valid_Seed (RNG.Modulus), "modulus seed invalid");

      RNG.Reset (Gen, 12_345);
      for Index in Expected'Range loop
         RNG.Draw (Gen, 100, Value);
         Check_Eq (Value, Expected (Index), "Draw(100) sequence");
      end loop;

      RNG.Reset (Gen, 12_345);
      RNG.Draw (Gen, 0, Value);
      Check_Eq (Value, 0, "Draw(0) returns zero");
      RNG.Draw (Gen, 100, Value);
      Check_Eq (Value, 9, "Draw(0) must not advance");

      RNG.Reset (Gen, 12_345);
      for Index in Unit_Expected'Range loop
         RNG.Unit_Roll (Gen, Value);
         Check_Eq (Value, Unit_Expected (Index), "Unit_Roll sequence");
      end loop;
      Check_Eq (Gen.Seed, 2_035_175_616, "Unit_Roll final seed");
   end Test_RNG_Determinism;

   procedure Test_Initial_State_And_Land_Price is
      State : Game_State;
   begin
      Initialize (State, 12_345);
      Check (Invariant (State), "initial invariant");
      Check_Eq (State.Year, 1, "initial year");
      Check_Eq (State.Population, 100, "initial population");
      Check_Eq (State.Land, 1_500, "initial land");
      Check_Eq (State.Grain, 5_000, "initial grain");
      Check_Eq (State.Unrest, 0, "initial unrest");
      Check_Eq (State.Rating, 85, "initial rating");
      Check_Eq (State.Locust_Timer, 869, "initial locust timer");
      Check_Eq (State.Random.Seed, 207_482_415, "initial RNG seed");
      Check (State.Ending = In_Progress, "initial ending");

      Generate_Land_Price (State);
      Check (Invariant (State), "price invariant");
      Check_Eq (State.Land_Price, 29, "seed 12345 land price");
      Check_Eq (State.Random.Seed, 1_790_989_824, "post-price RNG seed");
   end Test_Initial_State_And_Land_Price;

   procedure Test_Land_Market is
      State     : Game_State;
      Adjusted  : Long_Integer;
   begin
      Reset_State (State);
      Check_Eq (Max_Buy_Land (State, 29), 172, "max affordable land");
      Check (Can_Buy_Land (State, 29, 172), "can buy max land");
      Check (not Can_Buy_Land (State, 29, 173), "cannot exceed grain");
      Check (not Can_Buy_Land (State, 29, -1), "negative purchase rejected");
      Buy_Land (State, 29, 172);
      Check_Eq (State.Grain, 12, "grain after buying land");
      Check_Eq (State.Land, 1_672, "land after buying land");
      Check_Eq (State.Land_Bought, 172, "land bought ledger");
      Check_Eq (State.Grain_Land_Paid, 4_988, "land payment ledger");
      Buy_Land (State, 29, 0);
      Check_Eq (State.Grain, 12, "zero purchase keeps grain");
      Check_Eq (State.Land, 1_672, "zero purchase keeps land");
      Check_Eq (State.Land_Bought, 172, "zero purchase keeps ledger");

      Reset_State (State);
      Check_Eq
        (Adjusted_Sell_Price (State, 29, 150), 29,
         "ten percent sale keeps price");
      Check_Eq
        (Adjusted_Sell_Price (State, 29, 151), 28,
         "above ten percent drops once");
      Check_Eq
        (Adjusted_Sell_Price (State, 29, 374), 27,
         "large sale drops twice");
      Check_Eq
        (Adjusted_Sell_Price (State, 29, 375), 27,
         "twenty percent drops twice");
      Check_Eq
        (Adjusted_Sell_Price (State, 29, 1_499), 27,
         "large sale drops twice");
      Check_Eq
        (Adjusted_Sell_Price (State, 29, 0), 29,
         "zero sale keeps price");
      Check (Can_Sell_Land (State, 0), "zero sale allowed");
      Check (Can_Sell_Land (State, 1_499), "sale below owned allowed");
      Check (not Can_Sell_Land (State, 1_500), "cannot sell last acre");
      Check (not Can_Sell_Land (State, 1_501), "cannot oversell land");

      Sell_Land (State, 29, 375, Adjusted);
      Check_Eq (Adjusted, 27, "sale adjusted price");
      Check_Eq (State.Grain, 15_125, "grain after land sale");
      Check_Eq (State.Land, 1_125, "land after sale");
      Check_Eq (State.Land_Sold, 375, "land sold ledger");
      Check_Eq (State.Grain_Land_Received, 10_125, "sale proceeds ledger");

      Reset_State (State, Grain => 99_999_990);
      Sell_Land (State, 29, 100, Adjusted);
      Check_Eq (Adjusted, 29, "small sale price");
      Check_Eq (State.Grain, Max_Resource, "sale clamps grain");
      Check_Eq (State.Grain_Land_Received, 10, "clamped sale ledger");
      Check_Eq (State.Land, 1_400, "sale still removes land");

      Reset_State (State);
      Check_Eq (Max_Seeded_Acres (State), 1_000, "seed limited by people");
      Check (Can_Seed (State, 1_000), "can seed maximum");
      Check (Can_Seed (State, 0), "can seed zero");
      Check (not Can_Seed (State, 1_001), "cannot exceed seed limit");
      Check (not Can_Seed (State, -1), "negative seed rejected");
      Allocate_Seed (State, 1_000);
      Check_Eq (State.Grain, 4_000, "grain after seeding");
      Check_Eq (State.Seeded_Acres, 1_000, "seeded acres");
      Check_Eq (State.Seed_Used, 1_000, "seed ledger");
      Allocate_Food (State, 4_000);
      Check_Eq (State.Grain, 0, "grain after food");
      Check_Eq (State.Food_Allocated, 4_000, "food allocation");
      Check_Eq (State.Food_Used, 4_000, "food ledger");

      Reset_State (State, Grain => 500, Land => 500, Population => 1_000);
      Check_Eq (Max_Seeded_Acres (State), 500, "seed equality with grain and land");
      Check (Can_Seed (State, 500), "equality seed accepted");
      Reset_State (State, Population => 3);
      Check_Eq (Max_Seeded_Acres (State), 30, "seed limited by ten per person");
      Check (Can_Seed (State, 30), "equal population limit accepted");
      Check (not Can_Seed (State, 31), "above population limit rejected");
   end Test_Land_Market;

   procedure Test_Feeding is
      State    : Game_State;
      Start    : Long_Integer;
   begin
      Reset_State (State);
      State.Food_Allocated := 4_000;
      Start := State.Random.Seed;
      Resolve_Feeding (State);
      Check_Eq (State.Famine_Deaths, 0, "full feeding famine");
      Check_Eq (State.Population, 100, "full feeding population");
      Check_Eq (State.Unrest_Delta, 0, "full feeding delta");
      Check_Eq (State.Random.Seed, Start, "feeding consumes no RNG");

      Reset_State (State);
      State.Food_Allocated := 6_000;
      Resolve_Feeding (State);
      Check_Eq (State.Unrest_Delta, -5, "overfeeding credit capped");
      Check_Eq (State.Population, 100, "overfeeding does not add people");
      Check_Eq (State.Famine_Deaths, 0, "overfeeding famine");

      Reset_State (State);
      State.Food_Allocated := 4_120;
      Resolve_Feeding (State);
      Check_Eq (State.Unrest_Delta, -3, "small overfeeding credit");

      Reset_State (State);
      State.Food_Allocated := 3_880;
      Resolve_Feeding (State);
      Check_Eq (State.Famine_Deaths, 3, "small famine deaths");
      Check_Eq (State.Population, 97, "small famine population");
      Check_Eq (State.Unrest_Delta, 5, "small famine minimum delta");

      Reset_State (State);
      State.Food_Allocated := 3_600;
      Resolve_Feeding (State);
      Check_Eq (State.Famine_Deaths, 10, "larger famine deaths");
      Check_Eq (State.Population, 90, "larger famine population");
      Check_Eq (State.Unrest_Delta, 10, "larger famine delta");

      Reset_State (State);
      State.Food_Allocated := 0;
      Resolve_Feeding (State);
      Check_Eq (State.Famine_Deaths, 100, "total famine deaths");
      Check_Eq (State.Population, 0, "total famine population");
      Check_Eq (State.Unrest_Delta, 100, "total famine delta");

      Reset_State (State);
      State.Seeded_Acres := 500;
      State.Food_Allocated := 4_000;
      Resolve_Feeding (State);
      Check_Eq (State.Labor_Base, 25, "labor base after feeding");

      Reset_State (State);
      State.Seeded_Acres := 1_000;
      State.Food_Allocated := 3_880;
      Resolve_Feeding (State);
      Check_Eq (State.Population, 97, "post-famine population");
      Check_Eq (State.Labor_Base, 0, "labor base clamps after famine");
   end Test_Feeding;

   procedure Test_Harvest_Locust_Rats is
      State : Game_State;
   begin
      Reset_State (State);
      State.Grain := 4_000;
      State.Seeded_Acres := 1_000;
      State.Labor_Base := 0;
      State.Locust_Timer := 0;
      RNG.Reset (State.Random, 12_345);
      Process_Harvest_And_Rats (State);
      Check_Eq (State.Harvest_Yield, 5, "base harvest yield");
      Check_Eq (State.Harvest_Amount, 5_000, "base harvest amount");
      Check_Eq (State.Grain, 9_000, "grain after harvest");
      Check (not State.Locust_Occurred, "no locust");
      Check_Eq (State.Locust_Timer, 1_834, "timer after first year");
      Check_Eq (State.Rats_Loss, 0, "no rats");
      Check_Eq (State.Random.Seed, 2_035_175_616, "harvest final seed");

      Reset_State (State);
      State.Grain := 4_000;
      State.Seeded_Acres := 1_000;
      State.Labor_Base := 0;
      State.Locust_Timer := 9_000;
      RNG.Reset (State.Random, 12_345);
      Process_Harvest_And_Rats (State);
      Check (State.Locust_Occurred, "locust triggered");
      Check_Eq (State.Harvest_Yield, 1, "locust yield");
      Check_Eq (State.Harvest_Amount, 1_000, "locust harvest");
      Check_Eq (State.Grain, 5_000, "grain after locust harvest");
      Check_Eq (State.Locust_Timer, 0, "locust resets timer");
      Check_Eq (State.Rats_Loss, 0, "locust year no rats");
      Check_Eq (State.Random.Seed, 2_035_175_616, "locust final seed");

      Reset_State (State);
      State.Grain := 4_000;
      State.Seeded_Acres := 1_000;
      State.Labor_Base := 0;
      State.Locust_Timer := 0;
      RNG.Reset (State.Random, 4);
      Process_Harvest_And_Rats (State);
      Check_Eq (State.Harvest_Amount, 5_000, "rats-year harvest");
      Check_Eq (State.Rats_Loss, 749, "rat loss");
      Check_Eq (State.Grain, 8_251, "grain after rats");
      Check_Eq (State.Locust_Timer, 1_526, "rats-year timer");
      Check_Eq (State.Random.Seed, 1_792_290_985, "rats final seed");

      Reset_State (State, Population => 97);
      State.Grain := 4_000;
      State.Seeded_Acres := 1_000;
      State.Labor_Base := 0;
      State.Locust_Timer := 0;
      RNG.Reset (State.Random, 12_345);
      Process_Harvest_And_Rats (State);
      Check_Eq (State.Harvest_Amount, 4_850, "famine clamps harvested area");
      Check_Eq (State.Grain, 8_850, "grain after clamped harvest");
      Check_Eq (State.Random.Seed, 2_035_175_616, "clamped harvest seed");
   end Test_Harvest_Locust_Rats;

   procedure Test_Epidemics is
      State : Game_State;
   begin
      Reset_State (State);
      RNG.Reset (State.Random, 12_345);
      Process_Epidemics_And_Population (State, True);
      Check_Eq (State.Population, 110, "no epidemic population");
      Check_Eq (State.Births, 14, "no epidemic births");
      Check_Eq (State.Old_Age_Deaths, 4, "no epidemic old age");
      Check_Eq (State.Disease_Deaths, 0, "no epidemic deaths");
      Check_Eq (State.Unrest_Delta, 0, "no epidemic delta");
      Check_Eq (State.Random.Seed, 77_048_696, "no epidemic final seed");

      Reset_State (State);
      RNG.Reset (State.Random, 1);
      Process_Epidemics_And_Population (State, True);
      Check_Eq (State.Population, 52, "black death population");
      Check_Eq (State.Births, 5, "black death births");
      Check_Eq (State.Old_Age_Deaths, 3, "black death old age");
      Check_Eq (State.Disease_Deaths, 50, "black death deaths");
      Check_Eq (State.Unrest_Delta, 16, "black death delta");
      Check_Eq (State.Random.Seed, 1_622_650_073, "black death final seed");

      Reset_State (State);
      RNG.Reset (State.Random, 5_110);
      Process_Epidemics_And_Population (State, True);
      Check_Eq (State.Population, 94, "cholera population");
      Check_Eq (State.Births, 9, "cholera births");
      Check_Eq (State.Old_Age_Deaths, 5, "cholera old age");
      Check_Eq (State.Disease_Deaths, 10, "cholera deaths");
      Check_Eq (State.Unrest_Delta, 3, "cholera delta");
      Check_Eq (State.Random.Seed, 1_507_907_459, "cholera final seed");

      Reset_State (State);
      RNG.Reset (State.Random, 1);
      Process_Epidemics_And_Population (State, False);
      Check_Eq (State.Population, 96, "ineligible phase population");
      Check_Eq (State.Births, 0, "ineligible phase skips births");
      Check_Eq (State.Old_Age_Deaths, 4, "ineligible phase old age");
      Check_Eq (State.Disease_Deaths, 0, "ineligible phase skips disease");
      Check_Eq (State.Unrest_Delta, 0, "ineligible phase delta");
      Check_Eq (State.Random.Seed, 16_807, "ineligible phase one draw");
   end Test_Epidemics;

   procedure Test_War is
      State : Game_State;
      Start : Long_Integer;
   begin
      Reset_State (State, Population => 1);
      Start := State.Random.Seed;
      Begin_War_Phase (State);
      Check (State.War_Phase = War_Skipped, "small population skips war");
      Check (not State.War_Eligible, "small population not eligible");
      Check_Eq (State.Mercenaries_Hired, 0, "skip resets mercenaries");
      Check_Eq (State.Random.Seed, Start, "skip consumes no RNG");

      Reset_State (State);
      Begin_War_Phase (State);
      Check (State.War_Phase = War_No_Threat, "initial state no threat");
      Check (State.War_Eligible, "initial state war eligible");
      Check_Eq (State.Random.Seed, 1_790_989_824, "no-threat draw");

      Reset_State (State, Seed => 1, Grain => 10_000, Land => 3_000);
      Begin_War_Phase (State);
      Check (State.War_Phase = War_Threat, "seed 1 threat");
      Check (State.War_Eligible, "threat eligible");
      Check_Eq (State.War_W1, 1_000_000, "threat W1");
      Check_Eq (State.War_Wage, 107, "threat wage");
      Check_Eq (State.Random.Seed, 1_622_650_073, "threat draws");

      Prepare_War (State, Seed => 4, Wage => 100);
      Resolve_War_Phase (State, False, 10);
      Check (State.War_Result = War_Peace, "seed 4 peace");
      Check (State.War_Phase = War_Not_Ready, "resolve resets phase");
      Check_Eq (State.War_Weight, 150_000, "peace weight");
      Check_Eq (State.War_N1, 500_000, "peace N1");
      Check_Eq (State.Mercenaries_Hired, 10, "peace mercenaries");
      Check_Eq (State.Population, 100, "peace population");
      Check_Eq (State.Land, 1_500, "peace land");
      Check_Eq (State.Grain, 4_000, "peace grain after pay");
      Check_Eq (State.Mercenary_Payment, 1_000, "peace payment");
      Check (not State.Mercenary_Robbery, "peace no robbery");
      Check_Eq (State.War_Deaths, 0, "peace no deaths");
      Check_Eq (State.Unrest_Delta, 0, "peace no unrest");
      Check_Eq (State.Random.Seed, 67_228, "peace final seed");

      Prepare_War (State, Seed => 19_166, Wage => 100);
      Resolve_War_Phase (State, False, 10);
      Check (State.War_Result = War_Victory, "seed 19166 victory");
      Check_Eq (State.Population, 75, "victory population");
      Check_Eq (State.Land, 2_250, "victory land");
      Check_Eq (State.Grain, 5_250, "victory grain");
      Check_Eq (State.War_Deaths, 25, "victory war deaths");
      Check_Eq (State.Land_War_Change, 750, "victory land gain");
      Check_Eq (State.Grain_War_Change, 1_250, "victory grain gain");
      Check_Eq (State.Unrest_Delta, 66, "victory unrest");
      Check_Eq (State.Mercenary_Payment, 1_000, "victory payment");
      Check (not State.Mercenary_Robbery, "victory no robbery");
      Check_Eq (State.Random.Seed, 114_348_247, "victory final seed");

      Prepare_War (State, Seed => 19_162, Wage => 100);
      Resolve_War_Phase (State, False, 10);
      Check (State.War_Result = War_Defeat, "seed 19162 defeat");
      Check_Eq (State.Population, 50, "defeat population");
      Check_Eq (State.Land, 750, "defeat land");
      Check_Eq (State.Grain, 1_500, "defeat grain");
      Check_Eq (State.War_Deaths, 50, "defeat war deaths");
      Check_Eq (State.Land_War_Change, -750, "defeat land loss");
      Check_Eq (State.Grain_War_Change, -2_500, "defeat grain loss");
      Check_Eq (State.Unrest_Delta, 333, "defeat unrest");
      Check_Eq (State.Mercenary_Payment, 1_000, "defeat payment");
      Check (not State.Mercenary_Robbery, "defeat no robbery");
      Check_Eq (State.Random.Seed, 1_131_930_898, "defeat final seed");

      Prepare_War (State, Seed => 19_166, Wage => 1_000);
      Resolve_War_Phase (State, False, 10);
      Check (State.War_Result = War_Victory, "robbery case victory");
      Check_Eq (State.Population, 19, "robbery population");
      Check_Eq (State.Grain, 1_563, "robbery grain");
      Check_Eq (State.Robbery_Deaths, 56, "robbery deaths");
      Check_Eq (State.Grain_Robbery_Loss, 4_687, "robbery grain loss");
      Check_Eq (State.Mercenary_Payment, 0, "robbery no payment");
      Check (State.Mercenary_Robbery, "robbery flag");

      Prepare_War (State, Seed => 19_166, Wage => 100);
      Resolve_War_Phase (State, True, 10);
      Check (State.War_Result = War_Peace, "mobilized seed peace");
      Check_Eq (State.War_Weight, 480_000, "mobilized weight");
      Check_Eq (State.Unrest_Delta, 5, "mobilization adds five");
      Check_Eq (State.Grain, 4_000, "mobilized payment");
      Check_Eq (State.Random.Seed, 322_122_962, "mobilized final seed");
   end Test_War;

   procedure Test_Unrest_Endings_Rating is
      State : Game_State;
   begin
      Reset_State (State);
      State.Unrest := 80;
      State.Unrest_Delta := 3;
      Finish_Year (State);
      Check_Eq (State.Unrest, 83, "unrest accumulation");
      Check_Eq (State.Rating, 2, "rating after accumulation");
      Check (State.Ending = In_Progress, "still in progress");
      Check_Eq (Rating (State), 2, "rating function");

      State.Unrest := 84;
      State.Unrest_Delta := 1;
      Finish_Year (State);
      Check_Eq (State.Unrest, 85, "deposition unrest");
      Check_Eq (State.Rating, 0, "deposition rating");
      Check (State.Ending = Deposed, "deposition ending");

      State.Unrest := 99;
      State.Unrest_Delta := 1;
      Finish_Year (State);
      Check_Eq (State.Unrest, 100, "execution unrest");
      Check_Eq (State.Rating, -15, "execution rating");
      Check (State.Ending = Executed, "execution ending");

      State.Unrest := 3;
      State.Unrest_Delta := -5;
      Finish_Year (State);
      Check_Eq (State.Unrest, 0, "unrest clamps to zero");
      Check_Eq (State.Rating, 85, "rating resets with zero unrest");

      Reset_State (State, Population => 1);
      State.Unrest := 90;
      State.Unrest_Delta := 0;
      Finish_Year (State);
      Check (State.Ending = Emigrated, "emigration checked first");

      Reset_State (State);
      State.Mercenaries_Hired := 200;
      State.Grain := 5_000;
      State.Unrest := 0;
      State.Unrest_Delta := 0;
      Finish_Year (State);
      Check (State.Ending = Mercenaries_Seized_Power, "mercenary seizure");
      State.Mercenaries_Hired := 199;
      Finish_Year (State);
      Check (State.Ending = In_Progress, "below seizure threshold");
      State.Mercenaries_Hired := 200;
      State.Grain := 4_999;
      Finish_Year (State);
      Check (State.Ending = In_Progress, "seizure needs enough grain");

      Reset_State (State);
      State.Unrest := 5;
      State.Unrest_Delta := 4;
      State.Seeded_Acres := 1_000;
      State.Births := 10;
      State.Mercenaries_Hired := 3;
      State.Locust_Timer := 1_234;
      State.Land_Price := 29;
      Advance_Year (State);
      Check_Eq (State.Year, 2, "year advances");
      Check_Eq (State.Unrest, 5, "unrest persists");
      Check_Eq (State.Unrest_Delta, 0, "delta resets");
      Check_Eq (State.Births, 0, "births ledger resets");
      Check_Eq (State.Mercenaries_Hired, 0, "mercenaries reset");
      Check_Eq (State.Seeded_Acres, 0, "seeded acres reset");
      Check_Eq (State.Locust_Timer, 1_234, "locust timer persists");
      Check_Eq (State.Land_Price, 29, "land price persists until draw");
      Check (State.Ending = In_Progress, "ending remains in progress");
      Check (State.War_Phase = War_Not_Ready, "war phase resets");
   end Test_Unrest_Endings_Rating;

   procedure Run (Name : String; Proc : Test_Procedure) is
   begin
      Run_Test (Name, Proc);
   end Run;

begin
   Run ("rng_determinism", Test_RNG_Determinism'Access);
   Run ("initial_state_and_price", Test_Initial_State_And_Land_Price'Access);
   Run ("land_market", Test_Land_Market'Access);
   Run ("feeding", Test_Feeding'Access);
   Run ("harvest_locust_rats", Test_Harvest_Locust_Rats'Access);
   Run ("epidemics", Test_Epidemics'Access);
   Run ("war", Test_War'Access);
   Run ("unrest_endings_rating", Test_Unrest_Endings_Rating'Access);

   if Failed = 0 then
      Ada.Text_IO.Put_Line ("All 8 euforia_1984 unit tests passed.");
   else
      Ada.Text_IO.Put_Line ("Failures:" & Natural'Image (Failed));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Euforia_1984_Tests;
