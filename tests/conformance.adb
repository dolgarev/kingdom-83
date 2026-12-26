with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;
with GNAT.Expect;
with GNAT.OS_Lib;

procedure Conformance is

   Max_Years : constant Natural := 10;

   type Binary_Index is range 1 .. 3;
   type Test_Procedure is access procedure;
   type Rating_Kind is
     (Fantastic, Somewhat_Better, Nero_Ivan, National_Fink);

   type Snapshot is record
      Year         : Long_Integer := 0;
      Starved      : Long_Integer := 0;
      Immigrants   : Long_Integer := 0;
      Population   : Long_Integer := 0;
      Land         : Long_Integer := 0;
      Yield_Value  : Long_Integer := 0;
      Rats         : Long_Integer := 0;
      Grain        : Long_Integer := 0;
   end record;

   type Snapshot_List is array (1 .. Max_Years) of Snapshot;
   type Long_List is array (1 .. Max_Years) of Long_Integer;
   Zero_Snapshot : constant Snapshot := (others => 0);

   LF : constant String := Character'Val (10) & "";

   In_Year_Marker : constant String := "IN YEAR ";
   Price_Marker   : constant String := "LAND IS TRADING AT ";
   Plague_Marker  : constant String := "A HORRIBLE PLAGUE STRUCK!";
   Eof_Message    : constant String := "HAMURABI:  END OF INPUT.  GOODBYE.";
   Negative_Msg   :
     constant String :=
       "HAMURABI:  THAT NUMBER CANNOT BE NEGATIVE.  TRY AGAIN.";
   Bad_Number_Msg :
     constant String :=
       "HAMURABI:  I DO NOT UNDERSTAND THAT NUMBER.  TRY AGAIN.";

   Test_Failure : exception;
   Failed       : Natural := 0;

   type Final_Report is record
      Years : Long_Integer := 0;
      Avg   : Long_Integer := 0;
      Total : Long_Integer := 0;
      LPP   : Long_Integer := 0;
   end record;

   function Img (V : Long_Integer) return String is
   begin
      return Ada.Strings.Fixed.Trim (Long_Integer'Image (V), Ada.Strings.Left);
   end Img;

   function Binary_Name (B : Binary_Index) return String is
   begin
      case B is
         when 1 =>
            return "kingdom_83";
         when 2 =>
            return "kingdom_83_plus";
         when 3 =>
            return "kingdom_modern";
      end case;
   end Binary_Name;

   function Binary_Path (B : Binary_Index) return String is
   begin
      case B is
         when 1 =>
            return "./kingdom_83/dest/kingdom";
         when 2 =>
            return "./kingdom_83_plus/dest/kingdom";
         when 3 =>
            return "./kingdom_modern/dest/kingdom-main";
      end case;
   end Binary_Path;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Test_Failure with Message;
      end if;
   end Check;

   function Index_Of
     (Text : String; Pattern : String; From : Positive := 1) return Natural
   is
   begin
      if Text'Length = 0 or else Pattern'Length = 0 or else From > Text'Last
      then
         return 0;
      end if;
      return
        Ada.Strings.Fixed.Index
          (Source => Text, Pattern => Pattern, From => From);
   end Index_Of;

   function Contains (Text : String; Pattern : String) return Boolean is
   begin
      return Index_Of (Text, Pattern) /= 0;
   end Contains;

   function Count_Occurrences (Text : String; Pattern : String) return Natural is
      Pos   : Positive := 1;
      Found : Natural := 0;
      Idx   : Natural;
   begin
      if Text'Length = 0 or else Pattern'Length = 0 then
         return 0;
      end if;
      loop
         Idx := Index_Of (Text, Pattern, Pos);
         exit when Idx = 0;
         Found := Found + 1;
         Pos := Idx + Pattern'Length;
         exit when Pos > Text'Last;
      end loop;
      return Found;
   end Count_Occurrences;

   procedure Check_Contains
     (Text : String; Pattern : String; Context : String)
   is
   begin
      Check
        (Contains (Text, Pattern),
         Context & ": expected text not found: '" & Pattern & "'");
   end Check_Contains;

   procedure Check_Absent (Text : String; Pattern : String; Context : String) is
   begin
      Check
        (not Contains (Text, Pattern),
         Context & ": unexpected text found: '" & Pattern & "'");
   end Check_Absent;

   function Is_Space (C : Character) return Boolean is
   begin
      return C = ' '
        or else C = Character'Val (9)
        or else C = Character'Val (10)
        or else C = Character'Val (13);
   end Is_Space;

   procedure Parse_Digits
     (Text  : String;
      Pos   : in out Positive;
      Value : out Long_Integer;
      Found : out Boolean)
   is
   begin
      Value := 0;
      Found := False;
      while Pos <= Text'Last and then Is_Space (Text (Pos)) loop
         Pos := Pos + 1;
      end loop;
      if Pos > Text'Last
        or else Text (Pos) < '0'
        or else Text (Pos) > '9'
      then
         return;
      end if;
      Found := True;
      while Pos <= Text'Last
        and then Text (Pos) >= '0'
        and then Text (Pos) <= '9'
      loop
         Value :=
           Value * 10
           + Long_Integer (Character'Pos (Text (Pos)) - Character'Pos ('0'));
         Pos := Pos + 1;
      end loop;
   end Parse_Digits;

   procedure Expect_Exact
     (Text : String; Pos : in out Positive; Literal : String; Context : String)
   is
      Last_Index : constant Natural := Pos + Literal'Length - 1;
   begin
      if Pos > Text'Last
        or else Literal'Length = 0
        or else Last_Index > Text'Last
        or else Text (Pos .. Last_Index) /= Literal
      then
         raise Test_Failure with
           Context & ": expected '" & Literal & "' at offset "
           & Img (Long_Integer (Pos));
      end if;
      Pos := Last_Index + 1;
   end Expect_Exact;

   function Find_From
     (Text : String; Marker : String; Start : Positive; Idx : out Natural)
      return Boolean
   is
   begin
      if Start > Text'Last then
         Idx := 0;
         return False;
      end if;
      Idx := Index_Of (Text, Marker, Start);
      return Idx /= 0;
   end Find_From;

   procedure Parse_Number_After
     (Text     : String;
      Marker   : String;
      Start    : Positive;
      Value    : out Long_Integer;
      Next_Pos : out Positive;
      Found    : out Boolean;
      Context  : String)
   is
      Idx : Natural;
      P   : Positive;
   begin
      Value := 0;
      Next_Pos := Start;
      if not Find_From (Text, Marker, Start, Idx) then
         Found := False;
         return;
      end if;
      P := Idx + Marker'Length;
      Parse_Digits (Text, P, Value, Found);
      if not Found then
         raise Test_Failure with
           Context & ": expected number after '" & Marker & "'";
      end if;
      Next_Pos := P;
      Found := True;
   end Parse_Number_After;

   procedure Extract_Statuses
     (Text      : String;
      Snapshots : out Snapshot_List;
      Count     : out Natural)
   is
      Context    : constant String := "status extraction";
      Search_Pos : Positive := 1;
      P          : Positive;
      Next_Pos   : Positive;
      Idx        : Natural;
      Snap       : Snapshot;
      Found      : Boolean;
   begin
      Snapshots := [others => Zero_Snapshot];
      Count := 0;
      loop
         if Search_Pos > Text'Last then
            exit;
         end if;
         Idx := Index_Of (Text, In_Year_Marker, Search_Pos);
         exit when Idx = 0;
         Count := Count + 1;
         if Count > Max_Years then
            raise Test_Failure with Context & ": more than 10 status reports";
         end if;
         Snap := Zero_Snapshot;
         P := Idx + In_Year_Marker'Length;
         Parse_Digits (Text, P, Snap.Year, Found);
         Check (Found, Context & ": year number expected");
         Expect_Exact (Text, P, ", ", Context);
         Parse_Digits (Text, P, Snap.Starved, Found);
         Check (Found, Context & ": starved number expected");
         Expect_Exact (Text, P, " PEOPLE STARVED, ", Context);
         Parse_Digits (Text, P, Snap.Immigrants, Found);
         Check (Found, Context & ": immigrants number expected");
         Expect_Exact (Text, P, " CAME TO THE CITY.", Context);

         Parse_Number_After
           (Text, "POPULATION IS NOW ", P, Snap.Population, Next_Pos, Found,
            Context);
         Check (Found, Context & ": population marker missing");
         P := Next_Pos;
         Parse_Number_After
           (Text, "THE CITY NOW OWNS ", P, Snap.Land, Next_Pos, Found,
            Context);
         Check (Found, Context & ": land marker missing");
         P := Next_Pos;
         Parse_Number_After
           (Text, "YOU HARVESTED ", P, Snap.Yield_Value, Next_Pos, Found,
            Context);
         Check (Found, Context & ": yield marker missing");
         P := Next_Pos;
         Parse_Number_After
           (Text, "THE RATS ATE ", P, Snap.Rats, Next_Pos, Found, Context);
         Check (Found, Context & ": rats marker missing");
         P := Next_Pos;
         Parse_Number_After
           (Text, "YOU NOW HAVE ", P, Snap.Grain, Next_Pos, Found, Context);
         Check (Found, Context & ": grain marker missing");
         Snapshots (Count) := Snap;
         Search_Pos := Next_Pos;
      end loop;
   end Extract_Statuses;

   procedure Extract_Prices
     (Text   : String;
      Prices : out Long_List;
      Count  : out Natural)
   is
      Context : constant String := "price extraction";
      Pos     : Positive := 1;
      Idx     : Natural;
      Next    : Positive;
      Value   : Long_Integer;
      Found   : Boolean;
   begin
      Prices := [others => 0];
      Count := 0;
      loop
         if Pos > Text'Last then
            exit;
         end if;
         Idx := Index_Of (Text, Price_Marker, Pos);
         exit when Idx = 0;
         Count := Count + 1;
         if Count > Max_Years then
            raise Test_Failure with Context & ": more than 10 prices";
         end if;
         Pos := Idx + Price_Marker'Length;
         Parse_Digits (Text, Pos, Value, Found);
         Check (Found, Context & ": price number expected");
         Prices (Count) := Value;
         Expect_Exact (Text, Pos, " BUSHELS PER ACRE.", Context);
         Next := Pos;
         Pos := Next;
      end loop;
   end Extract_Prices;

   procedure Extract_Plague
     (Text   : String;
      Events : out Long_List;
      Count  : out Natural)
   is
      Context  : constant String := "plague extraction";
      Pos      : Positive := 1;
      Next_Pos : Positive;
      Value    : Long_Integer;
      Found    : Boolean;
   begin
      Events := [others => 0];
      Count := 0;
      loop
         Parse_Number_After
           (Text, Plague_Marker, Pos, Value, Next_Pos, Found, Context);
         exit when not Found;
         Count := Count + 1;
         if Count > Max_Years then
            raise Test_Failure with Context & ": more than 10 plague events";
         end if;
         Events (Count) := Value;
         Pos := Next_Pos;
         Expect_Exact (Text, Pos, " PEOPLE DIED.", Context);
      end loop;
   end Extract_Plague;

   procedure Extract_Final_Report
     (Text  : String;
      R     : out Final_Report;
      Count : out Natural)
   is
      Context : constant String := "final report extraction";
      Pos     : Positive := 1;
      Idx     : Natural;
      P       : Positive;
      Next    : Positive;
      Found   : Boolean;
   begin
      R := (others => 0);
      Count := 0;
      loop
         if Pos > Text'Last then
            exit;
         end if;
         Idx := Index_Of (Text, "IN YOUR ", Pos);
         exit when Idx = 0;
         Count := Count + 1;
         P := Idx + 8;
         Parse_Digits (Text, P, R.Years, Found);
         Check (Found, Context & ": years number expected");
         Expect_Exact (Text, P, "-YEAR TERM OF OFFICE, ", Context);
         Parse_Digits (Text, P, R.Avg, Found);
         Check (Found, Context & ": average number expected");
         Expect_Exact (Text, P, " PERCENT OF THE", Context);
         Parse_Number_After
           (Text,
            "POPULATION STARVED PER YEAR ON THE AVERAGE, I.E. A TOTAL OF",
            P, R.Total, Next, Found, Context);
         Check (Found, Context & ": total starvation marker missing");
         P := Next;
         Expect_Exact (Text, P, " PEOPLE DIED!!", Context);
         Parse_Number_After
           (Text, "YOU STARTED WITH 10 ACRES PER PERSON AND ENDED WITH",
            P, R.LPP, Next, Found, Context);
         Check (Found, Context & ": land per person marker missing");
         P := Next;
         Expect_Exact (Text, P, " ACRES PER PERSON.", Context);
         Pos := P;
      end loop;
   end Extract_Final_Report;

   function Has_Crash_Marker (Text : String) return Boolean is
   begin
      return Contains (Text, "Constraint_Error")
        or else Contains (Text, "Data_Error")
        or else Contains (Text, "End_Error")
        or else Contains (Text, "PROGRAM_ERROR")
        or else Contains (Text, "Storage_Error")
        or else Contains (Text, "raised ");
   end Has_Crash_Marker;

   function Read_File (Path : String) return String is
      File : File_Type;
      Text : Unbounded_String := Null_Unbounded_String;
   begin
      Open (File, In_File, Path);
      while not End_Of_File (File) loop
         Append (Text, Get_Line (File));
         Append (Text, LF);
      end loop;
      Close (File);
      return To_String (Text);
   exception
      when others =>
         if Is_Open (File) then
            Close (File);
         end if;
         raise;
   end Read_File;

   function Fixture_Path (Name : String; Extension : String) return String is
   begin
      return "tests/fixtures/" & Name & Extension;
   end Fixture_Path;

   --  GNAT.Expect.Get_Command_Output strips the final line terminator from
   --  the captured stdout. Remove the same terminator from the golden file
   --  before comparing the remaining bytes.
   function Without_Trailing_LF (S : String) return String is
   begin
      if S'Length > 0 and then S (S'Last) = Character'Val (10) then
         return S (S'First .. S'Last - 1);
      end if;
      return S;
   end Without_Trailing_LF;

   procedure Run_Binary
     (B      : Binary_Index;
      Input  : String;
      Output : out Unbounded_String)
   is
      Empty_Args : constant GNAT.OS_Lib.Argument_List (1 .. 0) :=
        [others => null];
      Status : aliased Integer := 0;
      Raw    :
        constant String :=
          GNAT.Expect.Get_Command_Output
            (Command    => Binary_Path (B),
             Arguments  => Empty_Args,
             Input      => Input,
             Status     => Status'Access,
             Err_To_Out => True);
   begin
      if Status /= 0 then
         raise Test_Failure with
           Binary_Name (B) & ": exit status " & Img (Long_Integer (Status))
           & "; output: " & Raw;
      end if;
      if Has_Crash_Marker (Raw) then
         raise Test_Failure with
           Binary_Name (B) & ": crash marker in output: " & Raw;
      end if;
      Output := To_Unbounded_String (Raw);
   end Run_Binary;

   procedure Assert_Full_Game_Output
     (Name                 : String;
      Text                 : String;
      Golden               : String;
      Expected_Average     : Long_Integer;
      Expected_Total       : Long_Integer;
      Expected_LPP         : Long_Integer;
      Expected_Rating      : Rating_Kind;
      Expected_Plague_1    : Long_Integer;
      Expected_Plague_2    : Long_Integer;
      Label                : String)
   is
      Ctx       : constant String := Label & "/" & Name;
      Snapshots : Snapshot_List;
      SCount    : Natural;
      Prices    : Long_List;
      PCount    : Natural;
      Plagues   : Long_List;
      PLCount   : Natural;
      FR        : Final_Report;
      FCount    : Natural;
      First     : Long_Integer;
      Distinct  : Boolean := False;
   begin
      Check
        (Text = Without_Trailing_LF (Golden),
         Ctx & ": output does not match its golden fixture");
      Check_Absent (Text, "END OF INPUT", Ctx);
      Check_Absent (Text, "IN YEAR 11", Ctx);

      Extract_Statuses (Text, Snapshots, SCount);
      Check
        (SCount = 10,
         Ctx & ": expected 10 status reports, got " & Img (Long_Integer (SCount)));
      for I in 1 .. 10 loop
         Check
           (Snapshots (I).Year = Long_Integer (I),
            Ctx & ": unexpected year in status report "
            & Img (Long_Integer (I)));
         Check
           (Snapshots (I).Yield_Value >= 1 and then Snapshots (I).Yield_Value <= 5,
            Ctx & ": yield out of 1..5 range in year " & Img (Long_Integer (I)));
         Check
           (Snapshots (I).Rats >= 0 and then Snapshots (I).Immigrants >= 0
            and then Snapshots (I).Population >= 0,
            Ctx & ": negative counter in year " & Img (Long_Integer (I)));
      end loop;

      Extract_Prices (Text, Prices, PCount);
      Check
        (PCount = 10,
         Ctx & ": expected 10 land prices, got " & Img (Long_Integer (PCount)));
      First := Prices (1);
      for I in 1 .. 10 loop
         Check
           (Prices (I) >= 17 and then Prices (I) <= 26,
            Ctx & ": land price out of range in year " & Img (Long_Integer (I)));
         if Prices (I) /= First then
            Distinct := True;
         end if;
      end loop;
      Check (Distinct, Ctx & ": all land prices were identical");

      Extract_Plague (Text, Plagues, PLCount);
      Check
        (PLCount = 2,
         Ctx & ": expected 2 plague events, got "
         & Img (Long_Integer (PLCount)));
      Check
        (Plagues (1) = Expected_Plague_1,
         Ctx & ": unexpected first plague death count");
      Check
        (Plagues (2) = Expected_Plague_2,
         Ctx & ": unexpected second plague death count");

      Extract_Final_Report (Text, FR, FCount);
      Check
        (FCount = 1,
         Ctx & ": expected one final report, got " & Img (Long_Integer (FCount)));
      Check (FR.Years = 10, Ctx & ": final report does not show 10 years");
      Check
        (FR.Avg = Expected_Average,
         Ctx & ": final report average mismatch");
      Check
        (FR.Total = Expected_Total,
         Ctx & ": final report total starved mismatch");
      Check
        (FR.LPP = Expected_LPP,
         Ctx & ": final report land per person mismatch");

      case Expected_Rating is
         when Fantastic =>
            Check_Contains (Text, "A FANTASTIC PERFORMANCE", Ctx);
         when Somewhat_Better =>
            Check_Contains (Text, "SOMEWHAT BETTER", Ctx);
         when Nero_Ivan =>
            Check_Contains (Text, "NERO AND IVAN IV", Ctx);
         when National_Fink =>
            Check_Contains (Text, "NATIONAL FINK!!!!", Ctx);
      end case;

      Check_Contains (Text, "SO LONG FOR NOW.", Ctx);
      Check_Absent (Text, "YOU STARVED", Ctx);
   end Assert_Full_Game_Output;

   procedure Run_Fixture_Test
     (Label             : String;
      Fixture           : String;
      Expected_Average  : Long_Integer;
      Expected_Total    : Long_Integer;
      Expected_LPP      : Long_Integer;
      Expected_Rating   : Rating_Kind;
      Expected_Plague_1 : Long_Integer;
      Expected_Plague_2 : Long_Integer)
   is
      Input  : constant String := Read_File (Fixture_Path (Fixture, ".in"));
      Golden : constant String := Read_File (Fixture_Path (Fixture, ".out"));
      Out_U  : Unbounded_String;
   begin
      for B in Binary_Index loop
         Run_Binary (B, Input, Out_U);
         Assert_Full_Game_Output
           (Binary_Name (B),
            To_String (Out_U),
            Golden,
            Expected_Average,
            Expected_Total,
            Expected_LPP,
            Expected_Rating,
            Expected_Plague_1,
            Expected_Plague_2,
            Label);
      end loop;
   end Run_Fixture_Test;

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

   procedure Append_Line (U : in out Unbounded_String; S : String) is
   begin
      Append (U, S);
      Append (U, LF);
   end Append_Line;

   procedure Test_C01 is
      Out_U : Unbounded_String;
      Ctx   : constant String := "C01";
   begin
      for B in Binary_Index loop
         Run_Binary (B, "N" & LF, Out_U);
         declare
            Text : constant String := To_String (Out_U);
            C    : constant String := Ctx & "/N/" & Binary_Name (B);
         begin
            Check_Contains (Text, "HAMURABI", C);
            Check_Contains
              (Text, "CREATIVE COMPUTING  MORRISTOWN, NEW JERSEY", C);
            Check_Contains
              (Text, "TRY YOUR HAND AT GOVERNING ANCIENT SUMERIA", C);
            Check_Contains (Text, "FOR A TEN-YEAR TERM OF OFFICE.", C);
            Check_Contains (Text, Eof_Message, C);
            Check_Absent (Text, "CONGRATULATIONS!", C);
            Check_Absent (Text, "SO LONG FOR NOW.", C);
            Check_Absent (Text, "IN YOUR ", C);
         end;

         Run_Binary (B, "Y" & LF, Out_U);
         declare
            Text : constant String := To_String (Out_U);
            C    : constant String := Ctx & "/Y/" & Binary_Name (B);
         begin
            Check_Contains (Text, "CONGRATULATIONS!", C);
            Check_Contains (Text, "20 BUSHELS", C);
            Check_Contains (Text, "10 ACRES", C);
            Check_Contains (Text, "45%", C);
            Check_Contains (Text, Eof_Message, C);
         end;

         Run_Binary (B, "yes" & LF, Out_U);
         declare
            Text : constant String := To_String (Out_U);
            C    : constant String := Ctx & "/yes/" & Binary_Name (B);
         begin
            Check_Contains (Text, "CONGRATULATIONS!", C);
            Check_Contains (Text, Eof_Message, C);
         end;

         Run_Binary (B, "no" & LF, Out_U);
         declare
            Text : constant String := To_String (Out_U);
            C    : constant String := Ctx & "/no/" & Binary_Name (B);
         begin
            Check_Absent (Text, "CONGRATULATIONS!", C);
            Check_Contains (Text, Eof_Message, C);
         end;

         Run_Binary (B, "maybe" & LF & "N" & LF, Out_U);
         declare
            Text : constant String := To_String (Out_U);
            C    : constant String := Ctx & "/maybe/" & Binary_Name (B);
         begin
            Check_Contains (Text, "HAMURABI:  PLEASE ANSWER Y OR N.", C);
            Check_Absent (Text, "CONGRATULATIONS!", C);
            Check_Contains (Text, Eof_Message, C);
         end;
      end loop;
   end Test_C01;

   procedure Test_C02 is
      Nines         : constant String (1 .. 300) := (others => '9');
      Input         : Unbounded_String :=
        To_Unbounded_String ("N" & LF);
      Control_Input : constant String :=
        "N" & LF & "0" & LF & "0" & LF & "2800" & LF & "0" & LF;
      Out_U         : Unbounded_String;
      Out_Control   : Unbounded_String;
      Ctx           : constant String := "C02";
   begin
      for Phase in 1 .. 4 loop
         Append_Line (Input, "");
         Append_Line (Input, "abc");
         Append_Line (Input, "-100");
         Append_Line (Input, "1000000001");
         Append_Line (Input, Nines);
         case Phase is
            when 1 | 2 | 4 =>
               Append_Line (Input, "0");
            when 3 =>
               Append_Line (Input, "2800");
         end case;
      end loop;

      for B in Binary_Index loop
         Run_Binary (B, To_String (Input), Out_U);
         declare
            Text : constant String := To_String (Out_U);
            C    : constant String := Ctx & "/" & Binary_Name (B);
         begin
            Check
              (Count_Occurrences (Text, Negative_Msg) = 4,
               C & ": expected 4 negative-number messages, got "
               & Img (Long_Integer (Count_Occurrences (Text, Negative_Msg))));
            Check
              (Count_Occurrences (Text, Bad_Number_Msg) = 16,
               C & ": expected 16 bad-number messages, got "
               & Img (Long_Integer (Count_Occurrences (Text, Bad_Number_Msg))));
            Check_Contains (Text, Eof_Message, C);
         end;

         Run_Binary (B, Control_Input, Out_Control);
         declare
            Text    : constant String := To_String (Out_U);
            Control : constant String := To_String (Out_Control);
            I1      : constant Natural := Index_Of (Text, "IN YEAR 2");
            I2      : constant Natural := Index_Of (Control, "IN YEAR 2");
            C       : constant String := Ctx & "/" & Binary_Name (B);
         begin
            Check (I1 /= 0, C & ": invalid run did not reach year 2");
            Check (I2 /= 0, C & ": control run did not reach year 2");
            Check
              (Text (I1 .. Text'Last) = Control (I2 .. Control'Last),
               C & ": rejected inputs changed the state");
         end;
      end loop;
   end Test_C02;

   procedure Test_C03 is
      Ctx   : constant String := "C03";
      Out_U : Unbounded_String;

      procedure Check_Eof (Data : String; Phase : String) is
      begin
         for B in Binary_Index loop
            Run_Binary (B, Data, Out_U);
            declare
               Text : constant String := To_String (Out_U);
               C    : constant String :=
                 Ctx & "/" & Phase & "/" & Binary_Name (B);
            begin
               Check_Contains (Text, Eof_Message, C);
               Check_Absent (Text, "IN YOUR ", C);
               Check_Absent (Text, "SO LONG FOR NOW.", C);
            end;
         end loop;
      end Check_Eof;
   begin
      Check_Eof ("", "instructions");
      Check_Eof ("N" & LF, "buy");
      Check_Eof ("N" & LF & "0" & LF, "sell");
      Check_Eof ("N" & LF & "0" & LF & "0" & LF, "feed");
      Check_Eof ("N" & LF & "0" & LF & "0" & LF & "2800" & LF, "plant");
   end Test_C03;

   procedure Test_C04 is
      Input : constant String :=
        "N" & LF & "1000000" & LF & "1000000000" & LF & "1000000001" & LF
        & "0" & LF & "0" & LF & "1000000000" & LF & "2800" & LF & "1000000"
        & LF & "0" & LF;
      Valid_Input : constant String :=
        "N" & LF & "1" & LF & "2000" & LF & "0" & LF;
      Out_U : Unbounded_String;
      Ctx   : constant String := "C04";
   begin
      for B in Binary_Index loop
         Run_Binary (B, Input, Out_U);
         declare
            Text : constant String := To_String (Out_U);
            C    : constant String := Ctx & "/limits/" & Binary_Name (B);
         begin
            Check
              (Count_Occurrences (Text, Bad_Number_Msg) = 1,
               C & ": expected exactly one bad-number message");
            Check
              (Count_Occurrences (Text, "THINK AGAIN") = 4,
               C & ": expected exactly four THINK AGAIN messages");
            Check_Contains
              (Text,
               "HAMURABI:  THINK AGAIN.  YOU HAVE ONLY 2800 BUSHELS OF GRAIN.",
               C);
            Check_Contains
              (Text,
               "HAMURABI:  THINK AGAIN.  YOU OWN ONLY 1000 ACRES.",
               C);
            Check_Absent (Text, "THAT NUMBER CANNOT BE NEGATIVE", C);
            Check_Contains (Text, Eof_Message, C);
         end;

         Run_Binary (B, Valid_Input, Out_U);
         declare
            Text : constant String := To_String (Out_U);
            C    : constant String := Ctx & "/valid/" & Binary_Name (B);
         begin
            Check_Contains (Text, "THE CITY NOW OWNS 1001 ACRES.", C);
            Check_Absent (Text, "I DO NOT UNDERSTAND THAT NUMBER", C);
            Check_Absent (Text, "THAT NUMBER CANNOT BE NEGATIVE", C);
            Check_Contains (Text, Eof_Message, C);
         end;
      end loop;
   end Test_C04;

   procedure Test_C05 is
      Input : constant String :=
        "N" & LF & "0" & LF & "0" & LF & "2800" & LF & "0" & LF;
      Out_U  : Unbounded_String;
      Prices : Long_List;
      PCount : Natural;
      Ctx    : constant String := "C05";
   begin
      for B in Binary_Index loop
         Run_Binary (B, Input, Out_U);
         declare
            Text : constant String := To_String (Out_U);
            C    : constant String := Ctx & "/" & Binary_Name (B);
         begin
            Check_Contains
              (Text, "IN YEAR 1, 0 PEOPLE STARVED, 5 CAME TO THE CITY.", C);
            Check_Contains (Text, "POPULATION IS NOW 100", C);
            Check_Contains (Text, "THE CITY NOW OWNS 1000 ACRES.", C);
            Check_Contains (Text, "YOU HARVESTED 3 BUSHELS PER ACRE.", C);
            Check_Contains (Text, "THE RATS ATE 200 BUSHELS.", C);
            Check_Contains (Text, "YOU NOW HAVE 2800 BUSHELS IN STORE.", C);
            Check_Contains
              (Text, "LAND IS TRADING AT 17 BUSHELS PER ACRE.", C);
            Extract_Prices (Text, Prices, PCount);
            Check (PCount >= 1, C & ": no land prices found");
            Check (Prices (1) /= 19, C & ": first price must not be hardcoded 19");
            for I in 1 .. PCount loop
               Check
                 (Prices (I) >= 17 and then Prices (I) <= 26,
                  C & ": price out of range");
            end loop;
            Check_Contains (Text, Eof_Message, C);
         end;
      end loop;
   end Test_C05;

   procedure Test_C06 is
      Out_U : Unbounded_String;
      Ctx   : constant String := "C06";
      Sell_Prompt  : constant String :=
        "HOW MANY ACRES DO YOU WISH TO SELL? ";
      Feed_Prompt  : constant String :=
        "HOW MANY BUSHELS DO YOU WISH TO FEED YOUR PEOPLE? ";
      Plant_Prompt : constant String :=
        "HOW MANY ACRES DO YOU WISH TO PLANT WITH SEED? ";
   begin
      for B in Binary_Index loop
         declare
            C : constant String := Ctx & "/buy-skip-sell/" & Binary_Name (B);
         begin
            Run_Binary
              (B, "N" & LF & "1" & LF & "2000" & LF & "0" & LF, Out_U);
            declare
               Text : constant String := To_String (Out_U);
            begin
               Check_Absent (Text, Sell_Prompt, C);
               Check_Contains (Text, Feed_Prompt, C);
               Check_Contains (Text, "THE CITY NOW OWNS 1001 ACRES.", C);
               Check_Contains (Text, Eof_Message, C);
            end;
         end;

         declare
            C : constant String := Ctx & "/oversell/" & Binary_Name (B);
         begin
            Run_Binary
              (B, "N" & LF & "0" & LF & "1001" & LF & "1000" & LF, Out_U);
            declare
               Text : constant String := To_String (Out_U);
            begin
               Check_Contains
                 (Text,
                  "HAMURABI:  THINK AGAIN.  YOU OWN ONLY 1000 ACRES.",
                  C);
               Check
                 (Count_Occurrences (Text, Sell_Prompt) = 2,
                  C & ": sell prompt should be shown twice");
               Check_Contains (Text, Eof_Message, C);
            end;
         end;

         declare
            C : constant String := Ctx & "/plant-limit/" & Binary_Name (B);
         begin
            Run_Binary
              (B,
               "N" & LF & "1" & LF & "2000" & LF & "1001" & LF & "1000" & LF,
               Out_U);
            declare
               Text : constant String := To_String (Out_U);
            begin
               Check_Contains
                 (Text,
                  "HAMURABI:  BUT YOU HAVE ONLY 100 PEOPLE TO TEND THE FIELDS!",
                  C);
               Check
                 (Count_Occurrences (Text, Plant_Prompt) = 2,
                  C & ": plant prompt should be shown twice");
               Check_Contains (Text, "IN YEAR 2", C);
               Check_Contains (Text, Eof_Message, C);
            end;
         end;
      end loop;
   end Test_C06;

   procedure Test_C07 is
      Input : constant String :=
        "N" & LF & "0" & LF & "0" & LF & "0" & LF & "0" & LF;
      Out_U : Unbounded_String;
      Ctx   : constant String := "C07";
   begin
      for B in Binary_Index loop
         Run_Binary (B, Input, Out_U);
         declare
            Text : constant String := To_String (Out_U);
            C    : constant String := Ctx & "/" & Binary_Name (B);
         begin
            Check_Contains
              (Text, "YOU STARVED 100 PEOPLE IN ONE YEAR!!!", C);
            Check_Contains
              (Text,
               "DUE TO THIS EXTREME MISMANAGEMENT YOU HAVE NOT ONLY",
               C);
            Check_Contains
              (Text,
               "BEEN IMPEACHED AND THROWN OUT OF OFFICE BUT YOU HAVE",
               C);
            Check_Contains
              (Text,
               "ALSO BEEN DECLARED PERSONA NON GRATA!!",
               C);
            Check_Contains
              (Text, "IN YOUR 1-YEAR TERM OF OFFICE, 100 PERCENT OF THE", C);
            Check_Contains (Text, "100 PEOPLE DIED!!", C);
            Check_Contains (Text, "0 ACRES PER PERSON.", C);
            Check_Contains (Text, "SO LONG FOR NOW.", C);
            Check_Absent (Text, "IN YEAR 2", C);
            Check_Absent (Text, "NATIONAL FINK", C);
            Check_Absent (Text, Eof_Message, C);
         end;
      end loop;
   end Test_C07;

   procedure Test_C08 is
   begin
      Run_Fixture_Test
        ("C08(12)", "full_12", 40, 188, 19, National_Fink, 32, 21);
      Run_Fixture_Test
        ("C08(17)", "full_17", 15, 97, 18, Nero_Ivan, 44, 34);
      Run_Fixture_Test
        ("C08(18)", "full_18", 10, 72, 16, Somewhat_Better, 47, 40);
      Run_Fixture_Test
        ("C08(fantastic)", "full_fantastic", 0, 0, 11, Fantastic, 52, 61);
   end Test_C08;

   procedure Test_C09 is
      Input       : constant String :=
        Read_File (Fixture_Path ("full_18", ".in"));
      Out1, Out2  : Unbounded_String;
      Outputs     : array (Binary_Index) of Unbounded_String;
      Short_Input : constant String :=
        "N" & LF & "0" & LF & "0" & LF & "2800" & LF & "0" & LF;
   begin
      for B in Binary_Index loop
         Run_Binary (B, Input, Out1);
         Run_Binary (B, Input, Out2);
         Check
           (Out1 = Out2,
            "C09: non-deterministic output for " & Binary_Name (B));
         Outputs (B) := Out1;
      end loop;
      Check
        (Outputs (1) = Outputs (2) and then Outputs (1) = Outputs (3),
         "C09: full-game output differs between implementations");

      for B in Binary_Index loop
         Run_Binary (B, Short_Input, Outputs (B));
      end loop;
      Check
        (Outputs (1) = Outputs (2) and then Outputs (1) = Outputs (3),
         "C09: short-game output differs between implementations");
   end Test_C09;

   procedure Test_C10 is
      Input     : constant String :=
        Read_File (Fixture_Path ("full_18", ".in"));
      Out_U     : Unbounded_String;
      Snapshots : Snapshot_List;
      SCount    : Natural;
      Plagues   : Long_List;
      PLCount   : Natural;
      Ctx       : constant String := "C10";
   begin
      for B in Binary_Index loop
         Run_Binary (B, Input, Out_U);
         declare
            Text : constant String := To_String (Out_U);
            C    : constant String := Ctx & "/" & Binary_Name (B);
         begin
            Extract_Statuses (Text, Snapshots, SCount);
            Check (SCount = 10, C & ": expected 10 status reports");
            for I in 1 .. 10 loop
               Check
                 (Snapshots (I).Yield_Value >= 1
                  and then Snapshots (I).Yield_Value <= 5,
                  C & ": yield out of 1..5 range in year " & Img (Long_Integer (I)));
               Check
                 (Snapshots (I).Rats >= 0,
                  C & ": negative rats in year " & Img (Long_Integer (I)));
               Check
                 (Snapshots (I).Immigrants >= 0,
                  C & ": negative immigrants in year " & Img (Long_Integer (I)));
               Check
                 (Snapshots (I).Population >= 0,
                  C & ": negative population in year " & Img (Long_Integer (I)));
            end loop;
            Extract_Plague (Text, Plagues, PLCount);
            Check
              (PLCount = 2,
               C & ": expected exactly two plague events");
            Check
              (Plagues (1) = 47 and then Plagues (2) = 40,
               C & ": plague deaths differ from the golden scenario");
            Check_Absent (Text, Eof_Message, C);
            Check_Contains (Text, "SO LONG FOR NOW.", C);
         end;
      end loop;
   end Test_C10;

   procedure Test_C11 is
   begin
      Run_Fixture_Test
        ("C11", "large_values", 10, 72, 16, Somewhat_Better, 47, 40);
   end Test_C11;

   procedure Test_C12 is
      Input : constant String :=
        "N" & LF & "0" & LF & "1000" & LF & "3000" & LF & "0" & LF & "0"
        & LF & "3000" & LF & "0" & LF;
      Sell_Prompt : constant String :=
        "HOW MANY ACRES DO YOU WISH TO SELL? ";
      Out_U : Unbounded_String;
      Ctx   : constant String := "C12";
   begin
      for B in Binary_Index loop
         Run_Binary (B, Input, Out_U);
         declare
            Text : constant String := To_String (Out_U);
            C    : constant String := Ctx & "/" & Binary_Name (B);
         begin
            Check
              (Count_Occurrences (Text, Sell_Prompt) = 1,
               C & ": sell prompt should appear only in year 1");
            Check_Contains (Text, "THE CITY NOW OWNS 0 ACRES.", C);
            Check_Absent (Text, "YOU OWN ONLY", C);
            Check_Contains (Text, "IN YEAR 3", C);
            Check_Contains (Text, Eof_Message, C);
         end;
      end loop;
   end Test_C12;

begin
   Run_Test ("test_c01_banner_and_instructions", Test_C01'Access);
   Run_Test ("test_c02_invalid_input_all_phases", Test_C02'Access);
   Run_Test ("test_c03_eof_in_each_phase", Test_C03'Access);
   Run_Test ("test_c04_limits_and_messages", Test_C04'Access);
   Run_Test ("test_c05_first_report_and_land_price", Test_C05'Access);
   Run_Test ("test_c06_buy_sell_and_plant_limit", Test_C06'Access);
   Run_Test ("test_c07_impeachment", Test_C07'Access);
   Run_Test ("test_c08_full_ten_year_cycle", Test_C08'Access);
   Run_Test ("test_c09_determinism_and_cross_build_equality", Test_C09'Access);
   Run_Test ("test_c10_status_invariants", Test_C10'Access);
   Run_Test ("test_c11_large_values_no_crash", Test_C11'Access);
   Run_Test ("test_c12_sell_all_land", Test_C12'Access);

   if Failed = 0 then
      Put_Line ("All 12 conformance tests passed for all three builds.");
   else
      Put_Line ("FAILED: " & Img (Long_Integer (Failed)) & " test(s).");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Conformance;
