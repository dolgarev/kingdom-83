package body Euforia.RNG with SPARK_Mode => On is
   procedure Reset (Gen : out Generator; Seed : Long_Integer) is
   begin
      Gen.Seed := Seed;
   end Reset;

   procedure Draw
     (Gen   : in out Generator;
      Limit : Long_Integer;
      Value : out Long_Integer)
   is
      Bucket : Long_Integer;
      Cutoff : Long_Integer;
   begin
      if Limit = 0 then
         Value := 0;
         return;
      end if;

      Bucket := Modulus / Limit;
      Cutoff := Bucket * Limit;

      loop
         Gen.Seed := (Multiplier * Gen.Seed) mod Modulus;
         exit when Gen.Seed <= Cutoff;
      end loop;

      Value := (Gen.Seed - 1) / Bucket;
   end Draw;

   procedure Draw_Range
     (Gen   : in out Generator;
      Low   : Long_Integer;
      High  : Long_Integer;
      Value : out Long_Integer)
   is
      Roll : Long_Integer;
   begin
      Draw (Gen, High - Low + 1, Roll);
      Value := Low + Roll;
   end Draw_Range;

   procedure Chance
     (Gen     : in out Generator;
      Percent : Long_Integer;
      Result  : out Boolean)
   is
      Roll : Long_Integer;
   begin
      Draw (Gen, 100, Roll);
      Result := Roll < Percent;
   end Chance;
end Euforia.RNG;
