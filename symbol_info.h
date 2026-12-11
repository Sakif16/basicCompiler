#include<bits/stdc++.h>
using namespace std;

class symbol_info
{
private:
    string name;
    string type;

    // Write necessary attributes to store what type of symbol it is (variable/array/function)
    string symbol_kind;
    // Write necessary attributes to store the type/return type of the symbol (int/float/void/...)
    string data_type;
    // Write necessary attributes to store the parameters of a function
    vector<pair<string,string>>params;
    // Write necessary attributes to store the array size if the symbol is an array
    int array_size;


public:
    symbol_info(string name, string type)
    {
        this->name = name;
        this->type = type;
        this->symbol_kind = "";
        this->data_type = "";
        this->array_size = 0;
        


    }
    string get_name()
    {
        return name;
    }
    string get_type()
    {
        return type;
    }
    void set_name(string name)
    {
        this->name = name;
    }
    void set_type(string type)
    {
        this->type = type;
    }
    // Write necessary functions to set and get the attributes
    string get_symbol_kind()

    {
        return symbol_kind;
    }
    void set_symbol_kind(string symbol_kind)
    {
        this->symbol_kind=symbol_kind;
    }


    string get_data_type()

    {
        return data_type;
    }
    void set_data_type(string data_type)
    {
        this->data_type=data_type;
    }


    int get_array_size()

    {
        return array_size;
    }
    void set_array_size(int array_size)
    {
        this->array_size=array_size;
    }



    vector<pair<string, string>> get_params() 
    {
        return params; 
    }
    void set_params(vector<pair<string, string>> params) 
    {
        this->params = params; 
    }
    int get_param_count()
    {
        return params.size(); 
    }


    ~symbol_info()
    {
        // Write necessary code to deallocate memory, if necessary
    }
};