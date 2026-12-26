with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Text_IO; use Ada.Text_IO;
with Kingdom_Logic; use Kingdom_Logic;

procedure Kingdom_Plus_Tests is
   Test_Failure : exception;
   Failed       : Natural := 0;
   type Test_Procedure is access procedure;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Test_Failure with Message;
      end if;
   end Check;

   procedure Run_Test (Name : String; Proc : Test_Procedure) is
   begin
      Proc.all;
      Put_Line ("OK   " & Name);
   exception
      when E : Test_Failure =>
         Failed := Failed + 1;
         Put_Line ("FAIL " & Name & ": " & Ada.Exceptions.Exception_Message (E));
      when E : others =>
         Failed := Failed + 1;
         Put_Line ("FAIL " & Name & ": " & Ada.Exceptions.Exception_Information (E));
   end Run_Test;

   procedure Test_Rng_Contract is
      Seed  : Long_Integer := 12_345;
      Value : Long_Integer := 0;
   begin
      Rules.Random_Range (Seed, 17, 26, Value);
      Check (Value = 17, "first price must be 17");
      Check (Seed = 207_482_415, "seed after first roll must be 207482415");
      Rules.Random_Range (Seed, 17, 26, Value);
      Check (Value = 25, "second price must be 25");
      Check (Seed = 1_790_989_824, "seed after second roll must be 1790989824");

      Seed := 12_345;
      Rules.Random_Range (Seed, 1, 5, Value);
      Check (Value = 1, "fresh 1..5 roll must be 1");
      Rules.Random_Range (Seed, 1, 5, Value);
      Check (Value = 5, "second 1..5 roll must be 5");
      Rules.Random_Range (Seed, 1, 5, Value);
      Check (Value = 5, "third 1..5 roll must be 5");
      Rules.Random_Range (Seed, 1, 5, Value);
      Check (Value = 1, "fourth 1..5 roll must be 1");
      Rules.Random_Range (Seed, 1, 100, Value);
      Check (Value = 2, "first 1..100 roll must be 2");
   end Test_Rng_Contract;

   procedure Test_Feeding is
   begin
      Check (Rules.Starved_After_Feeding (100, 0) = 100, "feed 0");
      Check (Rules.Starved_After_Feeding (100, 1500) = 25, "feed 1500");
      Check (Rules.Starved_After_Feeding (100, 1999) = 1, "feed 1999");
      Check (Rules.Starved_After_Feeding (100, 2000) = 0, "feed 2000");
      Check (Rules.Starved_After_Feeding (100, 2500) = 0, "overfeed");
      Check (Rules.Starved_After_Feeding (100, 2800) = 0, "feed all grain");
      Check (Rules.Starved_After_Feeding (0, 1000) = 0, "empty city");
   end Test_Feeding;

   procedure Test_Impeachment is
   begin
      Check (Rules.Year_Percent (45, 100) = 45, "percent 45/100");
      Check (Rules.Year_Percent (46, 100) = 46, "percent 46/100");
      Check (Rules.Year_Percent (0, 0) = 0, "percent zero population");
      Check (not Rules.Is_Impeached (45, 100), "45% must not impeach");
      Check (Rules.Is_Impeached (46, 100), "46% must impeach");
      Check (not Rules.Is_Impeached (0, 100), "0% must not impeach");
   end Test_Impeachment;

   procedure Test_Land_Limits is
   begin
      Check (Rules.Can_Afford (2800, 17, 164), "164 acres affordable");
      Check (not Rules.Can_Afford (2800, 17, 165), "165 acres unaffordable");
      Check (Rules.Can_Afford (2800, 17, 0), "zero acres affordable");
      Check (not Rules.Can_Afford (2800, 0, 1), "zero price rejected");
      Check (Rules.Can_Tend (100, 1000), "100 people can tend 1000 acres");
      Check (not Rules.Can_Tend (100, 1001), "100 people cannot tend 1001 acres");
      Check (Rules.Can_Tend (101, 1010), "101 people can tend 1010 acres");
      Check (not Rules.Can_Tend (101, 1011), "101 people cannot tend 1011 acres");
      Check (Rules.Seed_Needed (0) = 0, "seed for 0 acres");
      Check (Rules.Seed_Needed (1) = 0, "seed for 1 acre");
      Check (Rules.Seed_Needed (2) = 1, "seed for 2 acres");
      Check (Rules.Seed_Needed (1000) = 500, "seed for 1000 acres");
      Check (Rules.Seed_Needed (1001) = 500, "seed for 1001 acres");
   end Test_Land_Limits;

   procedure Test_Rats is
   begin
      Check (Rules.Rats_Eaten (1000, 2) = 500, "rats roll 2");
      Check (Rules.Rats_Eaten (1000, 4) = 250, "rats roll 4");
      Check (Rules.Rats_Eaten (1000, 1) = 0, "rats roll 1");
      Check (Rules.Rats_Eaten (1000, 3) = 0, "rats roll 3");
      Check (Rules.Rats_Eaten (1000, 5) = 0, "rats roll 5");
      Check (Rules.Rats_Eaten (999, 2) = 499, "rats floor division");
      Check (Rules.Rats_Eaten (0, 2) = 0, "rats with zero grain");
   end Test_Rats;

   procedure Test_Immigration is
   begin
      Check (Rules.Immigrants_For (1, 1000, 2800, 100) = 3, "base immigration");
      Check (Rules.Immigrants_For (3, 1000, 2000, 100) = 7, "roll 3 immigration");
      Check (Rules.Immigrants_For (5, 0, 0, 100) = 1, "zero resources");
      Check (Rules.Immigrants_For (3, 1000, 2000, 0) = 0, "zero population");
      Check (Rules.Immigrants_For (1, 0, 99, 100) = 1, "floor truncation");
   end Test_Immigration;

   procedure Test_Plague is
   begin
      Check (Rules.Plague_Survivors (103) = 51, "plague survivors 103");
      Check (Rules.Plague_Deaths (103) = 52, "plague deaths 103");
      Check (Rules.Plague_Survivors (100) = 50, "plague survivors 100");
      Check (Rules.Plague_Deaths (100) = 50, "plague deaths 100");
      Check (Rules.Plague_Survivors (1) = 0, "plague survivors 1");
      Check (Rules.Plague_Deaths (1) = 1, "plague deaths 1");
      Check (Rules.Plague_Survivors (0) = 0, "plague survivors 0");
      Check (Rules.Plague_Deaths (0) = 0, "plague deaths 0");
   end Test_Plague;

   procedure Test_Final_Metrics is
   begin
      Check (Rules.Average_Starvation (90, 4) = 22, "average starvation");
      Check (Rules.Average_Starvation (0, 0) = 0, "average without years");
      Check (Rules.Land_Per_Person (250, 30) = 8, "land per person");
      Check (Rules.Land_Per_Person (1000, 0) = 0, "land per person no population");
   end Test_Final_Metrics;

begin
   Run_Test ("plus_rng_contract", Test_Rng_Contract'Access);
   Run_Test ("plus_feeding", Test_Feeding'Access);
   Run_Test ("plus_impeachment", Test_Impeachment'Access);
   Run_Test ("plus_land_limits", Test_Land_Limits'Access);
   Run_Test ("plus_rats", Test_Rats'Access);
   Run_Test ("plus_immigration", Test_Immigration'Access);
   Run_Test ("plus_plague", Test_Plague'Access);
   Run_Test ("plus_final_metrics", Test_Final_Metrics'Access);

   if Failed = 0 then
      Put_Line ("All 8 kingdom_83_plus unit tests passed.");
   else
      Put_Line ("FAILED: kingdom_83_plus unit tests.");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Kingdom_Plus_Tests;
