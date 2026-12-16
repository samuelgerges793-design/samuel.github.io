#!/bin/bash
# unit_converter.sh - Unit Flip
# CPAN-133-0ND Project - Team Modders
# Samuel Gerges (Team Lead): Unit Categories, Decimal Precision
# Audrey Manangkil: Two-way Conversion, Conversion History
#
# How to run:  ./unit_converter.sh
#              ./unit_converter.sh history   (show the history and quit)
#              ./unit_converter.sh help      (show how to use it)

HISTORY_FILE="conversion_history.txt"


# ---------- Input checks ----------

# Keeps asking until the user types one number from 1 to $2
ask_choice() {
    echo -n "$1"
    read choice
    check=$(echo "$choice" | egrep "^[1-$2]$")
    while [ -z "$check" ]
    do
        echo "Error: enter a number from 1 to $2."
        echo -n "$1"
        read choice
        check=$(echo "$choice" | egrep "^[1-$2]$")
    done
}

# Keeps asking until the user types a number (decimals and negatives are OK)
ask_value() {
    echo -n "Enter the value to convert: "
    read value
    check=$(echo "$value" | egrep "^-?[0-9]+([.][0-9]+)?$")
    while [ -z "$check" ]
    do
        echo "Error: '$value' is not a number."
        echo -n "Enter the value to convert: "
        read value
        check=$(echo "$value" | egrep "^-?[0-9]+([.][0-9]+)?$")
    done
}


# ---------- Decimal Precision (Samuel) ----------

# Keeps asking until the user types 0, 1, 2, 3 or 4
ask_decimals() {
    echo -n "Enter decimal places [0-4]: "
    read places
    check=$(echo "$places" | egrep "^[0-4]$")
    while [ -z "$check" ]
    do
        echo "Error: enter a whole number from 0 to 4."
        echo -n "Enter decimal places [0-4]: "
        read places
        check=$(echo "$places" | egrep "^[0-4]$")
    done
}


# ---------- Conversion History (Audrey) ----------

# Rounds the result, prints it, and adds it to the history file
show_result() {
    rounded=$(printf "%.${places}f" $result)
    line="$value $from_unit = $rounded $to_unit"
    echo "Result: $line"
    echo "$(date) | $line" >> $HISTORY_FILE
}

view_history() {
    echo "===== CONVERSION HISTORY ====="
    if [ -s $HISTORY_FILE ]
    then
        cat $HISTORY_FILE
    else
        echo "No conversions saved yet."
    fi
}

clear_history() {
    echo -n "Are you sure you want to clear the history? (y/n): "
    read answer
    if [ "$answer" = "y" ]
    then
        > $HISTORY_FILE
        echo "History cleared."
    else
        echo "History was not cleared."
    fi
}


# ---------- Unit Categories (Samuel) + Two-way Conversion (Audrey) ----------
# Length and weight: change the value into a base unit (metres or kg),
# then into the unit the user wants. This works in both directions.
# bc does the maths because $(( )) only works with whole numbers.

# How many metres are in 1 of each length unit
length_unit() {
    case $1 in
        1) unit="km";     factor=1000 ;;
        2) unit="miles";  factor=1609.344 ;;
        3) unit="cm";     factor=0.01 ;;
        4) unit="inches"; factor=0.0254 ;;
        5) unit="feet";   factor=0.3048 ;;
    esac
}

convert_length() {
    echo "===== LENGTH UNITS ====="
    echo "1. Kilometers (km)"
    echo "2. Miles"
    echo "3. Centimeters (cm)"
    echo "4. Inches"
    echo "5. Feet"
    ask_choice "Convert FROM [1-5]: " 5
    from=$choice
    ask_choice "Convert TO [1-5]: " 5
    to=$choice
    if [ $from -eq $to ]
    then
        echo "Error: pick two different units."
        return
    fi

    ask_value
    case $value in
        -*) echo "Error: a length cannot be negative."
            return ;;
    esac
    ask_decimals

    length_unit $from
    from_unit=$unit
    from_factor=$factor
    length_unit $to
    to_unit=$unit
    to_factor=$factor

    result=$(echo "scale=6; $value * $from_factor / $to_factor" | bc)
    show_result
}

# How many kilograms are in 1 of each weight unit
weight_unit() {
    case $1 in
        1) unit="kg";  factor=1 ;;
        2) unit="lbs"; factor=0.45359237 ;;
    esac
}

convert_weight() {
    echo "===== WEIGHT UNITS ====="
    echo "1. Kilograms (kg)"
    echo "2. Pounds (lbs)"
    ask_choice "Convert FROM [1-2]: " 2
    from=$choice
    ask_choice "Convert TO [1-2]: " 2
    to=$choice
    if [ $from -eq $to ]
    then
        echo "Error: pick two different units."
        return
    fi

    ask_value
    case $value in
        -*) echo "Error: a weight cannot be negative."
            return ;;
    esac
    ask_decimals

    weight_unit $from
    from_unit=$unit
    from_factor=$factor
    weight_unit $to
    to_unit=$unit
    to_factor=$factor

    result=$(echo "scale=6; $value * $from_factor / $to_factor" | bc)
    show_result
}

# Temperature has its own formula for each direction
temp_unit() {
    case $1 in
        1) unit="C" ;;
        2) unit="F" ;;
        3) unit="K" ;;
    esac
}

convert_temperature() {
    echo "===== TEMPERATURE UNITS ====="
    echo "1. Celsius"
    echo "2. Fahrenheit"
    echo "3. Kelvin"
    ask_choice "Convert FROM [1-3]: " 3
    from=$choice
    ask_choice "Convert TO [1-3]: " 3
    to=$choice
    if [ $from -eq $to ]
    then
        echo "Error: pick two different units."
        return
    fi

    ask_value
    ask_decimals

    case "$from$to" in
        12) result=$(echo "scale=6; $value * 9 / 5 + 32" | bc) ;;              # C to F
        13) result=$(echo "scale=6; $value + 273.15" | bc) ;;                  # C to K
        21) result=$(echo "scale=6; ($value - 32) * 5 / 9" | bc) ;;            # F to C
        23) result=$(echo "scale=6; ($value - 32) * 5 / 9 + 273.15" | bc) ;;   # F to K
        31) result=$(echo "scale=6; $value - 273.15" | bc) ;;                  # K to C
        32) result=$(echo "scale=6; ($value - 273.15) * 9 / 5 + 32" | bc) ;;   # K to F
    esac

    temp_unit $from
    from_unit=$unit
    temp_unit $to
    to_unit=$unit
    show_result
}


# ---------- Main menu (keeps running until the user picks 6) ----------

main_menu() {
    menu=0
    while [ "$menu" != "6" ]
    do
        echo
        echo "========================"
        echo "  UNIT CONVERSION MENU"
        echo "========================"
        echo "1. Length (km, miles, cm, inches, feet)"
        echo "2. Weight (kg, lbs)"
        echo "3. Temperature (Celsius, Fahrenheit, Kelvin)"
        echo "4. View Conversion History"
        echo "5. Clear Conversion History"
        echo "6. Exit"
        echo "========================"
        ask_choice "Select an option [1-6]: " 6
        menu=$choice

        case $menu in
            1) convert_length ;;
            2) convert_weight ;;
            3) convert_temperature ;;
            4) view_history ;;
            5) clear_history ;;
        esac
    done
    echo "Thank you for using Unit Flip. Goodbye!"
}


# ---------- Start here: check the command-line arguments ----------
# No arguments = open the menu. "history" or "help" = do that one thing.

if [ $# -eq 0 ]
then
    main_menu
elif [ $# -gt 1 ]
then
    echo "Too many arguments. Usage: ./unit_converter.sh [history | help]"
elif [ "$1" = "history" ]
then
    view_history
elif [ "$1" = "help" ]
then
    echo "Usage: ./unit_converter.sh [history | help]"
else
    echo "Unknown option: $1. Usage: ./unit_converter.sh [history | help]"
fi
