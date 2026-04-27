LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY bin_to_bcd IS
    PORT(
        bin : IN  UNSIGNED(7 DOWNTO 0);
        bcd : OUT UNSIGNED(15 DOWNTO 0)
    );
END bin_to_bcd;

ARCHITECTURE behavioral OF bin_to_bcd IS
BEGIN
    PROCESS(bin)
        VARIABLE temp  : UNSIGNED(7 DOWNTO 0);
        VARIABLE dig0  : UNSIGNED(3 DOWNTO 0);
        VARIABLE dig1  : UNSIGNED(3 DOWNTO 0);
        VARIABLE dig2  : UNSIGNED(3 DOWNTO 0);
        VARIABLE dig3  : UNSIGNED(3 DOWNTO 0);
    BEGIN
        temp := bin;
        dig3 := (OTHERS => '0');
        dig2 := (OTHERS => '0');
        dig1 := (OTHERS => '0');
        dig0 := (OTHERS => '0');

        -- max 2 iterations (0-255, hundreds digit max is 2)
        FOR i IN 0 TO 2 LOOP
            IF temp >= 100 THEN
                temp := temp - 100;
                dig2 := dig2 + 1;
            END IF;
        END LOOP;

        -- max 9 iterations
        FOR i IN 0 TO 9 LOOP
            IF temp >= 10 THEN
                temp := temp - 10;
                dig1 := dig1 + 1;
            END IF;
        END LOOP;

        dig0 := temp(3 DOWNTO 0);

        bcd <= dig3 & dig2 & dig1 & dig0;
    END PROCESS;
END behavioral;